package com.example.shortvideo.statistics;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;

import java.util.List;
import java.util.Map;

@Mapper
public interface StatisticsMapper {
    @Select("SELECT s.* FROM v_video_statistics s JOIN videos v ON v.id=s.video_id " +
            "WHERE s.video_id=#{videoId} AND v.status='PUBLISHED'")
    Map<String, Object> videoStatistics(Long videoId);

    Map<String, Object> userStatistics(Long userId);

    Map<String, Object> platformSummary();

    List<Map<String, Object>> dailyPlayTrend(@Param("days") int days);

    List<Map<String, Object>> categoryPlayShare();

    List<Map<String, Object>> categoryTopVideos();

    List<Map<String, Object>> loyalViewers();

    List<Map<String, Object>> authorLeaderboard();

    List<Map<String, Object>> secondDegreeRecommendations(@Param("userId") Long userId);

    List<Map<String, Object>> commonFollowRecommendations(@Param("userId") Long userId);

    @Select("SELECT u.id, u.username, u.nickname, " +
            "(SELECT COUNT(*) FROM follow_relations f WHERE f.follower_id = u.id) AS following_count " +
            "FROM users u WHERE u.role = 'USER' AND u.status = 'ACTIVE' " +
            "ORDER BY following_count DESC, u.id ASC LIMIT 8")
    List<Map<String, Object>> graphSampleUsers();
}
