<script setup lang="ts">
import { useRouter } from 'vue-router'
import { useAuthStore } from './stores/auth'
import AppIcon from './components/AppIcon.vue'
import UserAvatar from './components/UserAvatar.vue'

const auth = useAuthStore()
const router = useRouter()

function logout() {
  auth.logout()
  router.push('/')
}
</script>

<template>
  <div class="app-shell">
    <header class="topbar">
      <div class="topbar-inner">
        <router-link to="/" class="brand">
          <span class="brand-mark" aria-hidden="true"><AppIcon name="play" :size="15" /></span>
          光流
        </router-link>

        <nav class="primary-nav" aria-label="主导航">
          <router-link to="/"><AppIcon name="compass" :size="15" />发现</router-link>
          <template v-if="auth.loggedIn">
            <router-link to="/works"><AppIcon name="video" :size="15" />我的作品</router-link>
            <router-link to="/center"><AppIcon name="user" :size="15" />个人中心</router-link>
            <router-link to="/behaviors"><AppIcon name="activity" :size="15" />行为查询</router-link>
          </template>
        </nav>

        <div class="account-nav">
          <template v-if="auth.loggedIn">
            <router-link to="/upload" class="nav-action primary">
              <AppIcon name="plus" :size="15" />发布
            </router-link>
            <router-link
              v-if="auth.user"
              :to="`/users/${auth.user.userId}`"
              class="account-profile"
              :title="auth.user.nickname">
              <UserAvatar :name="auth.user.nickname" :size="30" />
              <span class="account-name">{{ auth.user.nickname }}</span>
            </router-link>
            <button class="link-button" @click="logout">退出</button>
          </template>
          <router-link v-else to="/login" class="nav-action">登录 / 注册</router-link>
        </div>
      </div>
    </header>
    <main><router-view /></main>
    <footer>光流 · 数据库课程设计短视频数据管理系统</footer>
  </div>
</template>
