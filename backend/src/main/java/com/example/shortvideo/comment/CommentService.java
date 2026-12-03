package com.example.shortvideo.comment;

import com.example.shortvideo.common.api.PageResult;
import com.example.shortvideo.common.exception.BusinessException;
import com.example.shortvideo.security.SecurityUtils;
import com.example.shortvideo.video.Video;
import com.example.shortvideo.video.VideoMapper;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.StringUtils;

import java.util.Map;

@Service
public class CommentService {
    private final CommentMapper commentMapper;
    private final VideoMapper videoMapper;

    public CommentService(CommentMapper commentMapper, VideoMapper videoMapper) {
        this.commentMapper = commentMapper;
        this.videoMapper = videoMapper;
    }

    @Transactional(readOnly = true)
    public PageResult<Map<String, Object>> list(Long videoId, int page, int size) {
        Video video = videoMapper.findById(videoId);
        if (video == null || !"PUBLISHED".equals(video.getStatus())) {
            throw BusinessException.notFound("视频不存在或已删除");
        }
        int safePage = Math.max(page, 1);
        int safeSize = Math.min(Math.max(size, 1), 100);
        return new PageResult<>(commentMapper.list(videoId, (safePage - 1) * safeSize, safeSize),
                commentMapper.count(videoId), safePage, safeSize);
    }

    @Transactional
    public Long create(Long videoId, String content) {
        return create(videoId, content, null);
    }

    @Transactional
    public Long create(Long videoId, String content, String requestId) {
        if (!StringUtils.hasText(content)) throw BusinessException.badRequest("评论内容不能为空");
        if (content.trim().length() > 1000) throw BusinessException.badRequest("评论不能超过1000个字符");
        if (requestId != null && (!StringUtils.hasText(requestId) || requestId.trim().length() > 64)) {
            throw BusinessException.badRequest("请求编号不能为空且不能超过64个字符");
        }
        Video video = videoMapper.shareLockById(videoId);
        if (video == null || !"PUBLISHED".equals(video.getStatus())) {
            throw BusinessException.badRequest("视频不存在或已删除，不能评论");
        }
        Comment comment = new Comment();
        comment.setUserId(SecurityUtils.currentUserId());
        comment.setVideoId(videoId);
        comment.setContent(content.trim());
        comment.setRequestId(requestId == null ? null : requestId.trim());
        commentMapper.insert(comment);
        return comment.getId();
    }

    @Transactional
    public void delete(Long id) {
        if (commentMapper.softDelete(id, SecurityUtils.currentUserId()) == 0) {
            throw BusinessException.forbidden("这条评论可能已删除，或当前账号没有删除权限。");
        }
    }
}

