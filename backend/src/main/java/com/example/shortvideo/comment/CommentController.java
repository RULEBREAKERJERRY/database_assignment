package com.example.shortvideo.comment;

import com.example.shortvideo.common.api.ApiResponse;
import com.example.shortvideo.common.api.PageResult;
import org.springframework.web.bind.annotation.*;

import java.util.Map;

@RestController
@RequestMapping("/api")
public class CommentController {
    private final CommentService service;

    public CommentController(CommentService service) {
        this.service = service;
    }

    @GetMapping("/videos/{videoId}/comments")
    public ApiResponse<PageResult<Map<String, Object>>> list(@PathVariable Long videoId,
                                                             @RequestParam(defaultValue = "1") int page,
                                                             @RequestParam(defaultValue = "20") int size) {
        return ApiResponse.ok(service.list(videoId, page, size));
    }

    @PostMapping("/videos/{videoId}/comments")
    public ApiResponse<Long> create(@PathVariable Long videoId, @RequestBody CommentRequest request,
                                    @RequestHeader(value = "Idempotency-Key", required = false) String requestId) {
        return ApiResponse.ok(service.create(videoId, request.getContent(), requestId));
    }

    @DeleteMapping("/comments/{id}")
    public ApiResponse<Void> delete(@PathVariable Long id) {
        service.delete(id);
        return ApiResponse.ok();
    }

    public static class CommentRequest {
        private String content;

        public String getContent() { return content; }
        public void setContent(String content) { this.content = content; }
    }
}

