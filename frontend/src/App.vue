<script setup lang="ts">
import { useRouter } from 'vue-router'
import { useAuthStore } from './stores/auth'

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
      <div class="topbar-inner" :class="{ 'is-signed-in': auth.loggedIn }">
        <router-link to="/" class="brand">
          <span class="brand-mark" aria-hidden="true"></span>
          光影集
        </router-link>
        <nav class="primary-nav" aria-label="主导航">
          <router-link to="/">发现</router-link>
          <template v-if="auth.loggedIn">
            <router-link to="/works">我的作品</router-link>
            <router-link to="/center">个人中心</router-link>
            <router-link to="/behaviors">行为查询</router-link>
          </template>
        </nav>
        <div class="account-nav">
          <template v-if="auth.loggedIn">
            <router-link to="/upload" class="nav-action"><span aria-hidden="true">＋</span>发布</router-link>
            <router-link v-if="auth.user" :to="`/users/${auth.user.userId}`" class="account-profile" :title="auth.user.nickname">
              <span class="account-avatar" aria-hidden="true">{{ auth.user.nickname.slice(0, 1) }}</span>
              <span class="account-name">{{ auth.user.nickname }}</span>
            </router-link>
            <button class="link-button" @click="logout">退出</button>
          </template>
          <router-link v-else to="/login" class="nav-action">登录 / 注册 <span aria-hidden="true">↗</span></router-link>
        </div>
      </div>
    </header>
    <main><router-view /></main>
    <footer>数据库课程设计 · 短视频数据管理系统</footer>
  </div>
</template>

