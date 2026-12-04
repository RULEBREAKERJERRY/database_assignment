<script setup lang="ts">
import { computed, onMounted } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AppIcon from '../../components/AppIcon.vue'
import AuthCard from '../../components/AuthCard.vue'
import ThemeSelect from '../../components/ThemeSelect.vue'
import { useAuthStore, type AuthMode } from '../../stores/auth'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()

const initialMode = computed<AuthMode>(() =>
  route.query.mode === 'register' ? 'register' : 'login'
)

onMounted(() => {
  if (auth.dialogVisible) auth.closeAuth()
})

function onSuccess() {
  router.push(String(route.query.redirect || '/'))
}

function onClose() {
  router.push('/')
}
</script>

<template>
  <div class="login-route-page">
    <header class="login-route-topbar">
      <router-link to="/" class="brand" aria-label="图哔哩 Tubili">
        <span class="brand-mark"><AppIcon name="play" :size="15" /></span>
        <div class="brand-copy">
          <strong>图哔哩</strong>
          <span>Tubili</span>
        </div>
      </router-link>

      <div class="login-route-actions">
        <ThemeSelect />
        <router-link to="/" class="guest-pill">
          <span>返回发现广场</span>
          <AppIcon name="arrow-right" :size="15" />
        </router-link>
      </div>
    </header>

    <AuthCard
      :initial-mode="initialMode"
      @success="onSuccess"
      @close="onClose" />
  </div>
</template>

<style scoped>
.login-route-page {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 24px var(--page-gutter) 40px;
  background: var(--app-bg);
}

.login-route-topbar {
  display: flex;
  width: min(820px, 100%);
  align-items: center;
  justify-content: space-between;
  margin-bottom: 18px;
}

.login-route-actions {
  display: flex;
  align-items: center;
  gap: 8px;
}

.guest-pill {
  display: inline-flex;
  height: 36px;
  align-items: center;
  gap: 5px;
  padding: 0 14px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: var(--surface);
  color: var(--text-secondary);
  font-size: 13px;
  font-weight: 600;
  transition: border-color 0.16s ease, color 0.16s ease;
}
.guest-pill:hover {
  border-color: var(--brand);
  color: var(--brand-deep);
}

@media (max-width: 780px) {
  .login-route-topbar {
    width: min(440px, 100%);
  }
}
</style>
