package com.example.shortvideo.auth;

import javax.validation.constraints.NotBlank;
import javax.validation.constraints.Size;

public final class AuthDtos {
    private AuthDtos() {}

    public static class RegisterRequest {
        @NotBlank(message = "账号不能为空")
        @Size(min = 3, max = 50, message = "账号长度应为3至50个字符")
        private String username;
        @NotBlank(message = "密码不能为空")
        @Size(min = 6, max = 72, message = "密码长度应为6至72个字符")
        private String password;
        @NotBlank(message = "昵称不能为空")
        @Size(max = 50, message = "昵称不能超过50个字符")
        private String nickname;
        @Size(max = 255, message = "简介不能超过255个字符")
        private String bio = "";

        public String getUsername() { return username; }
        public void setUsername(String username) { this.username = username; }
        public String getPassword() { return password; }
        public void setPassword(String password) { this.password = password; }
        public String getNickname() { return nickname; }
        public void setNickname(String nickname) { this.nickname = nickname; }
        public String getBio() { return bio; }
        public void setBio(String bio) { this.bio = bio; }
    }

    public static class LoginRequest {
        @NotBlank(message = "账号不能为空")
        private String username;
        @NotBlank(message = "密码不能为空")
        private String password;

        public String getUsername() { return username; }
        public void setUsername(String username) { this.username = username; }
        public String getPassword() { return password; }
        public void setPassword(String password) { this.password = password; }
    }

    public static class LoginResponse {
        private String token;
        private Long userId;
        private String username;
        private String nickname;
        private String role;

        public LoginResponse() {}

        public LoginResponse(String token, Long userId, String username, String nickname, String role) {
            this.token = token;
            this.userId = userId;
            this.username = username;
            this.nickname = nickname;
            this.role = role;
        }

        public String getToken() { return token; }
        public void setToken(String token) { this.token = token; }
        public Long getUserId() { return userId; }
        public void setUserId(Long userId) { this.userId = userId; }
        public String getUsername() { return username; }
        public void setUsername(String username) { this.username = username; }
        public String getNickname() { return nickname; }
        public void setNickname(String nickname) { this.nickname = nickname; }
        public String getRole() { return role; }
        public void setRole(String role) { this.role = role; }
    }
}
