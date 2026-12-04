<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { useAuthStore } from './stores/auth'
import AuthDialog from './components/AuthDialog.vue'
import ThemeSelect from './components/ThemeSelect.vue'
import AppIcon, { type IconName } from './components/AppIcon.vue'
import UserAvatar from './components/UserAvatar.vue'

const auth = useAuthStore()
const route = useRoute()
const router = useRouter()

const collapsed = ref(false)
const globalKeyword = ref('')
const isAuthPage = computed(() => route.path === '/login')

watch(
  () => route.query.keyword,
  val => {
    globalKeyword.value = typeof val === 'string' ? val : ''
  },
  { immediate: true }
)

interface NavItem {
  to: string
  label: string
  icon: IconName
  authOnly?: boolean
  badge?: string
}

const discoverLinks = computed<NavItem[]>(() => {
  const links: NavItem[] = [{ to: '/', label: '发现广场', icon: 'compass' }]
  if (auth.isAdmin) links.push({ to: '/analytics', label: '数据洞察', icon: 'chart', badge: 'ADMIN' })
  return links
})

const studioLinks = computed<NavItem[]>(() => [
  { to: '/upload', label: '投稿发布', icon: 'upload', authOnly: true },
  { to: '/works', label: '作品管理', icon: 'video', authOnly: true }
])

const dataLinks = computed<NavItem[]>(() => [
  { to: '/center', label: '个人中心', icon: 'user', authOnly: true },
  {
    to: '/behaviors',
    label: auth.isAdmin ? '全平台行为记录' : '行为记录',
    icon: 'activity',
    authOnly: true,
    badge: auth.isAdmin ? 'ADMIN' : undefined
  }
])

function isActive(path: string) {
  if (path === '/') return route.path === '/'
  return route.path.startsWith(path)
}

function submitGlobalSearch() {
  const kw = globalKeyword.value.trim()
  const query = { ...route.query }
  if (kw) query.keyword = kw
  else delete query.keyword
  router.push({ path: '/', query })
}

function clearGlobalSearch() {
  globalKeyword.value = ''
  if (route.path === '/') {
    const query = { ...route.query }
    delete query.keyword
    router.replace({ path: '/', query })
  }
}

function logout() {
  auth.logout()
  router.push('/')
}
</script>

<template>
  <div v-if="isAuthPage" class="auth-standalone">
    <router-view />
  </div>

  <div v-else class="workspace-shell" :class="{ 'is-collapsed': collapsed }">
    <aside class="app-sidebar" aria-label="侧边主导航">
      <div class="sidebar-brand">
        <router-link to="/" class="brand" aria-label="图哔哩 Tubili">
          <span class="brand-mark" aria-hidden="true">
            <AppIcon name="play" :size="15" />
          </span>
          <div v-show="!collapsed" class="brand-copy">
            <strong>图哔哩</strong>
            <span>Tubili</span>
          </div>
        </router-link>
      </div>

      <div class="sidebar-scroll">
        <div class="nav-group">
          <span v-show="!collapsed" class="nav-group-label">内容门户</span>
          <router-link
            v-for="item in discoverLinks"
            :key="item.to"
            :to="item.to"
            class="side-link"
            :class="{ active: isActive(item.to) }"
            :title="collapsed ? item.label : undefined">
            <AppIcon :name="item.icon" :size="18" />
            <span v-show="!collapsed">{{ item.label }}</span>
            <span v-if="item.badge && !collapsed" class="side-badge">{{ item.badge }}</span>
          </router-link>
        </div>

        <div class="nav-group">
          <span v-show="!collapsed" class="nav-group-label">创作中心</span>
          <router-link
            v-for="item in studioLinks"
            :key="item.to"
            :to="item.to"
            class="side-link"
            :class="{ active: isActive(item.to) }"
            :title="collapsed ? item.label : undefined">
            <AppIcon :name="item.icon" :size="18" />
            <span v-show="!collapsed">{{ item.label }}</span>
          </router-link>
        </div>

        <div class="nav-group">
          <span v-show="!collapsed" class="nav-group-label">数据与追溯</span>
          <router-link
            v-for="item in dataLinks"
            :key="item.to"
            :to="item.to"
            class="side-link"
            :class="{ active: isActive(item.to) }"
            :title="collapsed ? item.label : undefined">
            <AppIcon :name="item.icon" :size="18" />
            <span v-show="!collapsed">{{ item.label }}</span>
            <span v-if="item.badge && !collapsed" class="side-badge">{{ item.badge }}</span>
          </router-link>
        </div>
      </div>

      <div class="sidebar-footer">
        <router-link
          v-if="auth.loggedIn && auth.user"
          :to="`/users/${auth.user.userId}`"
          class="sidebar-user"
          :title="auth.user.nickname">
          <UserAvatar :name="auth.user.nickname" :size="34" />
          <div v-show="!collapsed" class="sidebar-user-meta">
            <strong>{{ auth.user.nickname }}</strong>
            <span>{{ auth.isAdmin ? '平台管理员' : `@${auth.user.username}` }}</span>
          </div>
        </router-link>
        <a
          v-else
          href="/login"
          class="sidebar-login-card"
          :title="collapsed ? '登录 / 注册' : undefined"
          @click.prevent="auth.openAuth('login')">
          <AppIcon name="user" :size="17" />
          <span v-show="!collapsed">登录体验完整互动</span>
        </a>
      </div>
    </aside>

    <div class="workspace-main">
      <header class="app-topbar">
        <div class="topbar-left">
          <button
            type="button"
            class="icon-btn collapse-trigger"
            :aria-label="collapsed ? '展开侧边栏' : '收起侧边栏'"
            @click="collapsed = !collapsed">
            <AppIcon name="sidebar" :size="18" />
          </button>

          <router-link to="/" class="mobile-brand">
            <span class="brand-mark"><AppIcon name="play" :size="14" /></span>
            <strong>图哔哩</strong>
          </router-link>
        </div>

        <form class="topbar-search" role="search" @submit.prevent="submitGlobalSearch">
          <AppIcon name="search" :size="16" />
          <input
            v-model="globalKeyword"
            aria-label="全站搜索视频标题"
            placeholder="搜索视频标题" />
          <button
            v-if="globalKeyword"
            type="button"
            class="search-clear"
            aria-label="清空关键词"
            @click="clearGlobalSearch">
            ×
          </button>
          <button type="submit" class="search-submit">搜索</button>
        </form>

        <div class="topbar-right">
          <ThemeSelect />
          <template v-if="auth.loggedIn">
            <router-link to="/upload" class="upload-cta">
              <AppIcon name="upload" :size="15" />
              <span>投稿</span>
            </router-link>

            <router-link
              v-if="auth.user"
              :to="`/users/${auth.user.userId}`"
              class="topbar-user-pill"
              :title="`${auth.user.nickname} 的个人主页`">
              <UserAvatar :name="auth.user.nickname" :size="28" />
              <span class="account-name">{{ auth.user.nickname }}</span>
              <span v-if="auth.isAdmin" class="role-chip">管理员</span>
            </router-link>

            <button type="button" class="icon-btn logout-btn" title="退出登录" @click="logout">
              <AppIcon name="logout" :size="17" />
            </button>
          </template>
          <template v-else>
            <a href="/login" class="upload-cta" @click.prevent="auth.openAuth('login')">
              <AppIcon name="user" :size="15" />
              <span>登录 / 注册</span>
            </a>
          </template>
        </div>
      </header>

      <nav class="mobile-tabbar" aria-label="快捷导航">
        <router-link to="/" :class="{ active: isActive('/') }">
          <AppIcon name="compass" :size="16" />发现
        </router-link>
        <router-link v-if="auth.isAdmin" to="/analytics" :class="{ active: isActive('/analytics') }">
          <AppIcon name="chart" :size="16" />洞察
        </router-link>
        <router-link to="/upload" :class="{ active: isActive('/upload') }">
          <AppIcon name="upload" :size="16" />投稿
        </router-link>
        <router-link to="/works" :class="{ active: isActive('/works') }">
          <AppIcon name="video" :size="16" />作品
        </router-link>
        <router-link to="/center" :class="{ active: isActive('/center') }">
          <AppIcon name="user" :size="16" />中心
        </router-link>
        <router-link to="/behaviors" :class="{ active: isActive('/behaviors') }">
          <AppIcon name="activity" :size="16" />追溯
        </router-link>
      </nav>

      <main class="workspace-content">
        <router-view />
      </main>
    </div>
  </div>

  <AuthDialog />
</template>
