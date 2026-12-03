package com.example.shortvideo.statistics;

import com.example.shortvideo.common.api.ApiResponse;
import com.example.shortvideo.common.exception.BusinessException;
import com.example.shortvideo.security.SecurityUtils;
import com.example.shortvideo.user.User;
import com.example.shortvideo.user.UserMapper;
import org.springframework.web.bind.annotation.*;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api")
public class StatisticsController {
    private final StatisticsMapper mapper;
    private final UserMapper userMapper;

    public StatisticsController(StatisticsMapper mapper, UserMapper userMapper) {
        this.mapper = mapper;
        this.userMapper = userMapper;
    }

    @GetMapping("/videos/{videoId}/statistics")
    public ApiResponse<Map<String, Object>> video(@PathVariable Long videoId) {
        Map<String, Object> result = mapper.videoStatistics(videoId);
        if (result == null) throw BusinessException.notFound("视频不存在");
        return ApiResponse.ok(result);
    }

    @GetMapping("/users/{userId}/statistics")
    public ApiResponse<Map<String, Object>> user(@PathVariable Long userId) {
        if (userMapper.findById(userId) == null) throw BusinessException.notFound("用户不存在");
        return ApiResponse.ok(mapper.userStatistics(userId));
    }

    @GetMapping("/statistics/overview")
    public ApiResponse<Map<String, Object>> overview(@RequestParam(defaultValue = "14") int days) {
        int safeDays = Math.min(Math.max(days, 7), 60);
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("days", safeDays);
        result.put("summary", mapper.platformSummary());
        result.put("dailyTrend", mapper.dailyPlayTrend(safeDays));
        result.put("categoryShare", mapper.categoryPlayShare());
        result.put("categoryTopVideos", mapper.categoryTopVideos());
        result.put("loyalViewers", mapper.loyalViewers());
        result.put("authorLeaderboard", mapper.authorLeaderboard());
        return ApiResponse.ok(result);
    }

    @GetMapping("/statistics/recommendations")
    public ApiResponse<Map<String, Object>> recommendations(@RequestParam(required = false) Long userId) {
        Long sessionUserId = SecurityUtils.currentUserIdOrNull();
        List<Map<String, Object>> sampleUsers = mapper.graphSampleUsers();

        Long targetUserId = userId != null ? userId : sessionUserId;
        boolean usingFallback = false;

        if (targetUserId == null && !sampleUsers.isEmpty()) {
            targetUserId = ((Number) sampleUsers.get(0).get("id")).longValue();
            usingFallback = true;
        }

        User targetUser = targetUserId != null ? userMapper.findById(targetUserId) : null;
        if (targetUser != null && userId == null && "ADMIN".equals(targetUser.getRole()) && !sampleUsers.isEmpty()) {
            // 管理员账号本身不参与关注，默认展示首个活跃创作者视角以便直接观察递归图谱
            targetUserId = ((Number) sampleUsers.get(0).get("id")).longValue();
            targetUser = userMapper.findById(targetUserId);
            usingFallback = true;
        }

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("sampleUsers", sampleUsers);
        result.put("usingFallback", usingFallback);
        if (targetUser == null) {
            result.put("perspectiveUser", null);
            result.put("secondDegree", Collections.emptyList());
            result.put("commonFollows", Collections.emptyList());
            return ApiResponse.ok(result);
        }

        Map<String, Object> perspective = new LinkedHashMap<>();
        perspective.put("id", targetUser.getId());
        perspective.put("username", targetUser.getUsername());
        perspective.put("nickname", targetUser.getNickname());
        perspective.put("isCurrentSessionUser", sessionUserId != null && sessionUserId.equals(targetUser.getId()));

        result.put("perspectiveUser", perspective);
        result.put("secondDegree", mapper.secondDegreeRecommendations(targetUser.getId()));
        result.put("commonFollows", mapper.commonFollowRecommendations(targetUser.getId()));
        return ApiResponse.ok(result);
    }
}
