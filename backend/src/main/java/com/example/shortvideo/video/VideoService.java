package com.example.shortvideo.video;

import com.example.shortvideo.common.api.PageResult;
import com.example.shortvideo.common.exception.BusinessException;
import com.example.shortvideo.security.SecurityUtils;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionSynchronization;
import org.springframework.transaction.support.TransactionSynchronizationManager;
import org.springframework.util.StringUtils;
import org.springframework.web.multipart.MultipartFile;

import javax.imageio.ImageIO;
import javax.imageio.ImageReader;
import javax.imageio.stream.MemoryCacheImageInputStream;
import java.awt.image.BufferedImage;
import java.io.BufferedInputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.StandardCopyOption;
import java.util.Locale;
import java.util.Iterator;
import java.util.Map;
import java.util.UUID;

@Service
public class VideoService {
    private static final Logger log = LoggerFactory.getLogger(VideoService.class);
    private static final long MAX_VIDEO_BYTES = 200L * 1024 * 1024;
    private final VideoMapper videoMapper;

    public VideoService(VideoMapper videoMapper) {
        this.videoMapper = videoMapper;
    }

    @Value("${app.storage.video-directory}")
    private String videoDirectory;
    @Value("${app.storage.public-prefix}")
    private String publicPrefix;

    public PageResult<Map<String, Object>> list(String keyword, Long authorId, Long categoryId,
                                                 int page, int size, boolean includeDeleted) {
        int safePage = Math.max(page, 1);
        int safeSize = Math.min(Math.max(size, 1), 50);
        String normalized = StringUtils.hasText(keyword) ? keyword.trim() : null;
        return new PageResult<>(videoMapper.list(normalized, authorId, categoryId, includeDeleted,
                (safePage - 1) * safeSize, safeSize),
                videoMapper.count(normalized, authorId, categoryId, includeDeleted), safePage, safeSize);
    }

    public Map<String, Object> detail(Long id, boolean includeDeleted) {
        Map<String, Object> result = videoMapper.detail(id, includeDeleted);
        if (result == null) throw BusinessException.notFound("视频不存在或已删除");
        return result;
    }

    @Transactional
    public Long upload(String title, String description, Long categoryId, MultipartFile file, MultipartFile cover) {
        if (file == null || file.isEmpty()) throw BusinessException.badRequest("请选择视频文件");
        if (file.getSize() > MAX_VIDEO_BYTES) {
            throw new BusinessException(HttpStatus.PAYLOAD_TOO_LARGE, "视频不能超过 200 MB，请选择较小的文件");
        }
        validateMetadata(title, description, categoryId);
        // 浏览器上传通常带 video/* 类型；部分客户端（curl、移动端、某些采集工具）会退化为
        // application/octet-stream，此时以扩展名白名单作为补充判断，避免误拒合法视频。
        String contentType = file.getContentType();
        String original = file.getOriginalFilename();
        String extension = original != null && original.lastIndexOf('.') >= 0
                ? original.substring(original.lastIndexOf('.')).toLowerCase(Locale.ROOT) : ".mp4";
        if (".avi".equalsIgnoreCase(extension) || (contentType != null
                && contentType.matches("(?i)video/(x-msvideo|avi|msvideo|x-ms-video|vnd\\.avi)(?:\\s*;.*)?"))) {
            throw BusinessException.badRequest("不支持上传 AVI 视频，请选择 MP4 或 WebM 等受支持的格式");
        }
        boolean extensionAllowed = extension.matches("\\.(mp4|webm|mov|m4v|ogg)");
        boolean contentTypeAllowed = contentType == null
                || contentType.startsWith("video/")
                || ("application/octet-stream".equals(contentType) && extensionAllowed);
        if (!contentTypeAllowed) {
            throw BusinessException.badRequest("此文件格式暂不支持");
        }
        if (!extensionAllowed) throw BusinessException.badRequest("此文件格式暂不支持");
        Long authorId = SecurityUtils.currentUserId();
        BufferedImage coverImage = cover == null ? null : readCover(cover);
        String mediaId = UUID.randomUUID().toString();
        String storedName = mediaId + extension;
        Path directory = Paths.get(videoDirectory).toAbsolutePath().normalize();
        Path target = directory.resolve(storedName).normalize();
        Path coverTarget = coverImage == null ? null : directory.resolve(mediaId + ".jpg");
        if (!target.startsWith(directory)) throw BusinessException.badRequest("无法保存此文件，请重新选择视频后再试。");

        try (BufferedInputStream input = new BufferedInputStream(file.getInputStream())) {
            input.mark(16);
            if (!matchesVideoHeader(input.readNBytes(16), extension, file.getSize())) {
                throw BusinessException.badRequest("无法读取此视频，文件可能已损坏或格式不受支持。");
            }
            input.reset();
            Files.createDirectories(directory);
            Files.copy(input, target, StandardCopyOption.REPLACE_EXISTING);
            if (coverTarget != null && !ImageIO.write(coverImage, "jpeg", coverTarget.toFile())) {
                throw new IOException("JPEG writer unavailable");
            }
        } catch (IOException ex) {
            deleteUploadFiles(target, coverTarget);
            throw new IllegalStateException("视频文件保存失败", ex);
        }

        Video video = new Video();
        video.setAuthorId(authorId);
        video.setCategoryId(categoryId);
        video.setTitle(title.trim());
        video.setDescription(description == null ? "" : description.trim());
        video.setFilePath(publicPrefix + storedName);
        if (coverTarget != null) video.setCoverPath(publicPrefix + coverTarget.getFileName());
        try {
            videoMapper.insert(video);
            if (TransactionSynchronizationManager.isSynchronizationActive()) {
                TransactionSynchronizationManager.registerSynchronization(new TransactionSynchronization() {
                    @Override
                    public void afterCompletion(int status) {
                        if (status != STATUS_COMMITTED) deleteUploadFiles(target, coverTarget);
                    }
                });
            }
        } catch (RuntimeException ex) {
            deleteUploadFiles(target, coverTarget);
            throw ex;
        }
        return video.getId();
    }

    private BufferedImage readCover(MultipartFile cover) {
        if (cover.isEmpty() || cover.getSize() > 2 * 1024 * 1024) {
            throw BusinessException.badRequest("封面图片大小须在 2 MB 以内");
        }
        try (var input = cover.getInputStream(); var imageInput = new MemoryCacheImageInputStream(input)) {
            Iterator<ImageReader> readers = ImageIO.getImageReaders(imageInput);
            if (!readers.hasNext()) throw BusinessException.badRequest("封面须为有效的 JPEG 图片");
            ImageReader reader = readers.next();
            try {
                if (!reader.getFormatName().equalsIgnoreCase("JPEG")) {
                    throw BusinessException.badRequest("封面须为有效的 JPEG 图片");
                }
                reader.setInput(imageInput, true, true);
                if (reader.getWidth(0) > 960 || reader.getHeight(0) > 960) {
                    throw BusinessException.badRequest("封面图片宽高均须在 960 像素以内");
                }
                return reader.read(0);
            } finally {
                reader.dispose();
            }
        } catch (IOException ex) {
            throw BusinessException.badRequest("无法读取封面图片");
        }
    }

    private void deleteUploadFiles(Path target, Path coverTarget) {
        for (Path path : new Path[] {target, coverTarget}) {
            if (path == null) continue;
            try {
                Files.deleteIfExists(path);
            } catch (IOException ex) {
                log.warn("无法清理投稿文件 {}", path, ex);
            }
        }
    }

    private boolean matchesVideoHeader(byte[] header, String extension, long fileSize) {
        if (header.length < 16) return false;
        if (extension.equals(".webm")) {
            return ByteBuffer.wrap(header).getInt() == 0x1A45DFA3; // EBML header
        }
        if (extension.equals(".ogg")) {
            return new String(header, 0, 4, StandardCharsets.US_ASCII).equals("OggS") && header[4] == 0;
        }

        long boxSize = Integer.toUnsignedLong(ByteBuffer.wrap(header).getInt());
        String boxType = new String(header, 4, 4, StandardCharsets.US_ASCII);
        if (boxType.equals("ftyp")) {
            String brand = new String(header, 8, 4, StandardCharsets.US_ASCII);
            return boxSize >= 16 && boxSize <= fileSize
                    && (brand.matches("isom|iso[2-9]|mp4[12]|avc1|dash|M4V |MSNV")
                    || (extension.equals(".mov") && brand.equals("qt  ")));
        }
        // Older QuickTime files may start with a media or movie atom instead of ftyp.
        return extension.equals(".mov") && boxSize >= 8 && boxSize <= fileSize
                && (boxType.equals("moov") || boxType.equals("mdat") || boxType.equals("wide"));
    }

    @Transactional
    public void update(Long id, Long categoryId, String title, String description) {
        validateMetadata(title, description, categoryId);
        Video video = new Video();
        video.setId(id);
        video.setAuthorId(SecurityUtils.currentUserId());
        video.setCategoryId(categoryId);
        video.setTitle(title.trim());
        video.setDescription(description == null ? "" : description.trim());
        if (videoMapper.updateOwned(video) == 0) throw BusinessException.forbidden("此作品可能已删除，或当前账号没有编辑权限。");
    }

    @Transactional
    public void delete(Long id) {
        if (videoMapper.softDeleteOwned(id, SecurityUtils.currentUserId()) == 0) {
            throw BusinessException.forbidden("此作品可能已删除，或当前账号没有删除权限。");
        }
    }

    private void validateMetadata(String title, String description, Long categoryId) {
        if (!StringUtils.hasText(title)) throw BusinessException.badRequest("标题不能为空");
        if (title.trim().length() > 120) throw BusinessException.badRequest("标题不能超过120个字符");
        if (description != null && description.trim().length() > 1000) {
            throw BusinessException.badRequest("简介不能超过1000个字符");
        }
        if (categoryId == null || videoMapper.categoryExists(categoryId) == 0) {
            throw BusinessException.badRequest("视频分类不存在");
        }
    }
}

