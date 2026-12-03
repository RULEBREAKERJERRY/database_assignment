package com.example.shortvideo.interaction;

import com.example.shortvideo.common.api.ApiResponse;
import com.example.shortvideo.common.api.PageResult;
import com.example.shortvideo.security.SecurityUtils;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.*;
import org.springframework.format.annotation.DateTimeFormat;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class InteractionController {
    private final InteractionService service;
    private final InteractionMapper mapper;

    public InteractionController(InteractionService service, InteractionMapper mapper) {
        this.service = service;
        this.mapper = mapper;
    }

    @PostMapping("/videos/{videoId}/play")
    public ApiResponse<Boolean> play(@PathVariable Long videoId, @RequestHeader("Idempotency-Key") String requestId) {
        return ApiResponse.ok(service.play(videoId, requestId));
    }

    @PostMapping("/videos/{videoId}/share")
    public ApiResponse<Boolean> share(@PathVariable Long videoId, @RequestHeader("Idempotency-Key") String requestId) {
        return ApiResponse.ok(service.share(videoId, requestId));
    }

    @PostMapping("/videos/{videoId}/like")
    public ApiResponse<Void> like(@PathVariable Long videoId, @RequestHeader("Idempotency-Key") String requestId) {
        service.like(videoId, requestId);
        return ApiResponse.ok();
    }

    @DeleteMapping("/videos/{videoId}/like")
    public ApiResponse<Void> unlike(@PathVariable Long videoId, @RequestHeader("Idempotency-Key") String requestId) {
        service.unlike(videoId, requestId);
        return ApiResponse.ok();
    }

    @PostMapping("/videos/{videoId}/favorite")
    public ApiResponse<Void> favorite(@PathVariable Long videoId, @RequestHeader("Idempotency-Key") String requestId) {
        service.favorite(videoId, requestId);
        return ApiResponse.ok();
    }

    @DeleteMapping("/videos/{videoId}/favorite")
    public ApiResponse<Void> unfavorite(@PathVariable Long videoId, @RequestHeader("Idempotency-Key") String requestId) {
        service.unfavorite(videoId, requestId);
        return ApiResponse.ok();
    }

    @GetMapping("/videos/{videoId}/interaction-state")
    public ApiResponse<Map<String, Boolean>> state(@PathVariable Long videoId) {
        return ApiResponse.ok(service.currentState(videoId));
    }

    @GetMapping("/me/likes")
    public ApiResponse<List<Map<String, Object>>> likes() {
        return ApiResponse.ok(mapper.currentLikes(SecurityUtils.currentUserId()));
    }

    @GetMapping("/me/favorites")
    public ApiResponse<List<Map<String, Object>>> favorites() {
        return ApiResponse.ok(mapper.currentFavorites(SecurityUtils.currentUserId()));
    }

    @GetMapping("/me/history")
    @Transactional(readOnly = true)
    public ApiResponse<?> history(
            @RequestParam(defaultValue = "1") int page,
            @RequestParam(defaultValue = "20") int size,
            @RequestParam(defaultValue = "false") boolean includeTotal,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime start,
            @RequestParam(required = false) @DateTimeFormat(iso = DateTimeFormat.ISO.DATE_TIME) LocalDateTime end) {
        int safePage = Math.max(page, 1);
        int safeSize = Math.min(Math.max(size, 1), 100);
        Long userId = SecurityUtils.currentUserId();
        List<Map<String, Object>> items = mapper.playHistory(userId, start, end,
                (safePage - 1L) * safeSize, safeSize);
        if (!includeTotal) return ApiResponse.ok(items);
        return ApiResponse.ok(new PageResult<>(items, mapper.countPlayHistory(userId, start, end),
                safePage, safeSize));
    }
}

