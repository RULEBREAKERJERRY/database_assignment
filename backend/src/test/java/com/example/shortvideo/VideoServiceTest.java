package com.example.shortvideo;

import com.example.shortvideo.common.exception.BusinessException;
import com.example.shortvideo.security.UserPrincipal;
import com.example.shortvideo.video.Video;
import com.example.shortvideo.video.VideoMapper;
import com.example.shortvideo.video.VideoService;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.api.io.TempDir;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.test.util.ReflectionTestUtils;

import javax.imageio.ImageIO;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.stream.Stream;

import static org.junit.jupiter.api.Assertions.assertArrayEquals;
import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.spy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class VideoServiceTest {
    @Mock private VideoMapper videoMapper;
    private VideoService service;

    @Test
    void rejectsVideoOneByteOverLimitBeforeReadingIt() throws Exception {
        MockMultipartFile file = spy(sampleVideo());
        when(file.getSize()).thenReturn(200L * 1024 * 1024 + 1);

        BusinessException error = assertThrows(BusinessException.class,
                () -> service.upload("测试", "", 1L, file, null));

        assertEquals(HttpStatus.PAYLOAD_TOO_LARGE, error.getStatus());
        verify(file, never()).getInputStream();
        verify(videoMapper, never()).insert(any());
    }

    @ParameterizedTest
    @ValueSource(strings = {"plain text file with a fake extension", "RIFF0000AVI LIST", "\u0089PNG\r\n\u001a\n0000IHDR"})
    void rejectsNonMp4ContentsBeforeStoring(String contents, @TempDir Path directory) throws Exception {
        ReflectionTestUtils.setField(service, "videoDirectory", directory.toString());
        when(videoMapper.categoryExists(1L)).thenReturn(1);
        MockMultipartFile file = new MockMultipartFile("file", "renamed.mp4", "video/mp4",
                contents.getBytes(StandardCharsets.ISO_8859_1));

        BusinessException error = assertThrows(BusinessException.class, () -> service.upload("测试", "", 1L, file, null));

        assertEquals(HttpStatus.BAD_REQUEST, error.getStatus());
        verify(videoMapper, never()).insert(any());
        try (Stream<Path> stored = Files.list(directory)) {
            assertEquals(0, stored.count());
        }
    }

    @Test
    void acceptsVideoAtSizeLimitAndKeepsItsHeader(@TempDir Path directory) throws Exception {
        ReflectionTestUtils.setField(service, "videoDirectory", directory.toString());
        ReflectionTestUtils.setField(service, "publicPrefix", "/media/videos/");
        when(videoMapper.categoryExists(1L)).thenReturn(1);
        byte[] video = Files.readAllBytes(Path.of("../storage/videos/food-czech-goulash.webm"));
        MockMultipartFile file = spy(new MockMultipartFile("file", "sample.webm", "video/webm", video));
        when(file.getSize()).thenReturn(200L * 1024 * 1024);

        service.upload("测试", "", 1L, file, null);

        verify(videoMapper).insert(any());
        try (Stream<Path> stored = Files.list(directory)) {
            assertArrayEquals(video, Files.readAllBytes(stored.findFirst().orElseThrow()));
        }
    }

    @Test
    void savesSelectedCoverAndItsPublicPath(@TempDir Path directory) throws Exception {
        ReflectionTestUtils.setField(service, "videoDirectory", directory.toString());
        ReflectionTestUtils.setField(service, "publicPrefix", "/media/videos/");
        when(videoMapper.categoryExists(1L)).thenReturn(1);

        service.upload("测试", "", 1L, sampleVideo(), sampleCover());

        ArgumentCaptor<Video> savedVideo = ArgumentCaptor.forClass(Video.class);
        verify(videoMapper).insert(savedVideo.capture());
        String coverPath = savedVideo.getValue().getCoverPath();
        Path coverFile = directory.resolve(coverPath.substring("/media/videos/".length()));
        assertEquals(32, ImageIO.read(coverFile.toFile()).getWidth());
    }

    @Test
    void rejectsFakeJpegWithoutWritingMedia(@TempDir Path directory) throws Exception {
        ReflectionTestUtils.setField(service, "videoDirectory", directory.toString());
        when(videoMapper.categoryExists(1L)).thenReturn(1);
        MockMultipartFile fakeCover = new MockMultipartFile("cover", "cover.jpg", "image/jpeg", new byte[] {1, 2, 3});

        BusinessException error = assertThrows(BusinessException.class,
                () -> service.upload("测试", "", 1L, sampleVideo(), fakeCover));

        assertEquals(HttpStatus.BAD_REQUEST, error.getStatus());
        verify(videoMapper, never()).insert(any());
        try (Stream<Path> stored = Files.list(directory)) {
            assertEquals(0, stored.count());
        }
    }

    @Test
    void removesVideoAndCoverWhenInsertFails(@TempDir Path directory) throws Exception {
        ReflectionTestUtils.setField(service, "videoDirectory", directory.toString());
        when(videoMapper.categoryExists(1L)).thenReturn(1);
        when(videoMapper.insert(any())).thenThrow(new IllegalStateException("insert failed"));

        assertThrows(IllegalStateException.class, () -> service.upload("测试", "", 1L, sampleVideo(), sampleCover()));

        try (Stream<Path> stored = Files.list(directory)) {
            assertEquals(0, stored.count());
        }
    }

    private MockMultipartFile sampleVideo() throws Exception {
        byte[] video = Files.readAllBytes(Path.of("../storage/videos/food-czech-goulash.webm"));
        return new MockMultipartFile("file", "sample.webm", "video/webm", video);
    }

    private MockMultipartFile sampleCover() throws Exception {
        ByteArrayOutputStream image = new ByteArrayOutputStream();
        ImageIO.write(new BufferedImage(32, 18, BufferedImage.TYPE_INT_RGB), "jpeg", image);
        return new MockMultipartFile("cover", "cover.jpg", "image/jpeg", image.toByteArray());
    }

    @BeforeEach
    void setUp() {
        service = new VideoService(videoMapper);
        UserPrincipal principal = new UserPrincipal(7L, "tester", "hash", "USER", true);
        SecurityContextHolder.getContext().setAuthentication(
                new UsernamePasswordAuthenticationToken(principal, null, principal.getAuthorities()));
    }

    @AfterEach
    void tearDown() {
        SecurityContextHolder.clearContext();
    }

    /**
     * 越权删除：SQL 里带 author_id = 当前用户，命中 0 行即为越权。
     * 这里刻意不先查一次「视频属于谁」再判断——那样会多一次查询，
     * 而且在并发下仍有 TOCTOU 窗口；用带条件的 UPDATE 一次完成校验与写入。
     */
    @Test
    void deletingOthersVideoIsForbidden() {
        when(videoMapper.softDeleteOwned(42L, 7L)).thenReturn(0);

        BusinessException ex = assertThrows(BusinessException.class, () -> service.delete(42L));

        assertEquals(HttpStatus.FORBIDDEN, ex.getStatus());
        assertEquals("此作品可能已删除，或当前账号没有删除权限。", ex.getMessage());
    }
}
