<script setup lang="ts">
import { reactive, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import { useAuthStore } from '../../stores/auth'
import samplePoster from '../../assets/sample-video-poster.webp'

const mode = ref<'login' | 'register'>('login')
const busy = ref(false)
const form = reactive({ username: '', password: '', nickname: '', bio: '' })
const auth = useAuthStore()
const router = useRouter()
const route = useRoute()

const demoAccounts = [
  { username: 'Tom', label: 'Tom · 创作者' },
  { username: 'Jerry', label: 'Jerry · 互动者' },
  { username: 'preview_lin', label: '林岚 · 美食/音乐' },
  { username: 'admin', label: 'admin · 平台管理员' }
]

function fillDemo(username: string) {
  mode.value = 'login'
  form.username = username
  form.password = 'password'
}

async function submit() {
  busy.value = true
  try {
    const response = mode.value === 'login'
      ? await http.post('/auth/login', { username: form.username, password: form.password })
      : await http.post('/auth/register', form)
    const result = dataOf<any>(response)
    auth.save(result.token, result)
    ElMessage.success(mode.value === 'login' ? '登录成功' : '注册成功')
    router.push(String(route.query.redirect || '/'))
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="auth-page">
    <header class="auth-topbar">
      <router-link to="/" class="brand">
        <span class="brand-mark"><AppIcon name="play" :size="15" /></span>
        <strong>光流 LightStream</strong>
      </router-link>
      <router-link to="/" class="guest-link">
        先逛逛发现广场 <AppIcon name="arrow-right" :size="15" />
      </router-link>
    </header>

    <div class="auth-shell">
      <section class="auth-visual">
        <img :src="samplePoster" alt="" />
        <div class="visual-overlay">
          <span class="visual-brand">
            <AppIcon name="sparkles" :size="15" />
            MySQL 8.0 短视频数据管理平台
          </span>

          <div class="visual-copy">
            <h1>让每一次播放与互动，都有迹可循</h1>
            <p>支持多分区视频浏览、悬停预览、状态与事件双轨记录、全局行为审计及多维指标实时核验。</p>
          </div>

          <div class="visual-metrics" aria-hidden="true">
            <span>8 大内容分区</span>
            <span>状态/事件双轨表</span>
            <span>触发器状态审计</span>
            <span>幂等防重计数</span>
          </div>
        </div>
      </section>

      <section class="auth-form-panel">
        <div class="form-copy">
          <h2>{{ mode === 'login' ? '欢迎登录光流' : '注册创作者账号' }}</h2>
          <p>{{ mode === 'login' ? '登录即可发布短视频、参与互动并追溯历史明细。' : '同一账号兼具观看互动与作品发布能力。' }}</p>
        </div>

        <el-segmented
          v-model="mode"
          :options="[{ label: '账号登录', value: 'login' }, { label: '新用户注册', value: 'register' }]" />

        <el-form label-position="top" @submit.prevent="submit">
          <el-form-item label="登录账号">
            <el-input v-model="form.username" maxlength="50" placeholder="请输入用户名" />
          </el-form-item>
          <el-form-item v-if="mode === 'register'" label="公开昵称">
            <el-input v-model="form.nickname" maxlength="50" placeholder="展示在主页和评论区的昵称" />
          </el-form-item>
          <el-form-item label="登录密码">
            <el-input v-model="form.password" type="password" show-password placeholder="请输入密码" />
          </el-form-item>
          <el-form-item v-if="mode === 'register'" label="个人简介">
            <el-input v-model="form.bio" type="textarea" :rows="3" maxlength="255" placeholder="一句话介绍你的创作方向（选填）" />
          </el-form-item>
          <el-button type="primary" native-type="submit" :loading="busy" class="submit-button">
            {{ mode === 'login' ? '立即登录' : '注册并自动登录' }}
          </el-button>
        </el-form>

        <div class="demo-account">
          <div class="demo-head">
            <span>课程演示快捷填入（点击即填，密码均为 <code>password</code>）</span>
          </div>
          <div class="demo-chips">
            <button
              v-for="acct in demoAccounts"
              :key="acct.username"
              type="button"
              :class="{ active: form.username === acct.username }"
              @click="fillDemo(acct.username)">
              {{ acct.label }}
            </button>
          </div>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.auth-page {
  min-height: 100vh;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: 24px var(--page-gutter) 40px;
  background:
    radial-gradient(circle at 12% 18%, rgb(251 86 120 / 9%), transparent 34%),
    radial-gradient(circle at 88% 82%, rgb(0 174 236 / 9%), transparent 34%),
    var(--app-bg);
}

.auth-topbar {
  display: flex;
  width: min(1000px, 100%);
  align-items: center;
  justify-content: space-between;
  margin-bottom: 18px;
}
.auth-topbar .brand strong {
  font-size: 16px;
  font-weight: 750;
}
.guest-link {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  padding: 7px 14px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: var(--surface);
  color: var(--text-secondary);
  font-size: 13px;
  font-weight: 600;
  transition: border-color 0.16s ease, color 0.16s ease;
}
.guest-link:hover {
  border-color: var(--brand);
  color: var(--brand-deep);
}

.auth-shell {
  display: grid;
  width: min(1000px, 100%);
  overflow: hidden;
  border: 1px solid var(--line);
  border-radius: 22px;
  background: var(--surface);
  grid-template-columns: minmax(0, 1.08fr) 440px;
  box-shadow: 0 24px 64px -12px rgb(15 23 42 / 12%);
}

.auth-visual {
  position: relative;
  min-height: 580px;
  overflow: hidden;
  background: #0b0e14;
}
.auth-visual img {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  opacity: 0.58;
}
.visual-overlay {
  position: absolute;
  inset: 0;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  padding: 36px;
  background:
    linear-gradient(155deg, rgb(15 23 42 / 40%) 0%, rgb(15 23 42 / 86%) 100%);
  color: #fff;
}
.visual-brand {
  display: inline-flex;
  width: max-content;
  align-items: center;
  gap: 7px;
  padding: 7px 13px;
  border: 1px solid rgb(255 255 255 / 22%);
  border-radius: 999px;
  background: rgb(255 255 255 / 12%);
  backdrop-filter: blur(8px);
  font-size: 12.5px;
  font-weight: 650;
}
.visual-copy h1 {
  max-width: 430px;
  margin: 0;
  font-size: clamp(28px, 3.4vw, 40px);
  font-weight: 750;
  letter-spacing: -0.03em;
  line-height: 1.2;
}
.visual-copy p {
  max-width: 410px;
  margin: 14px 0 0;
  color: rgb(255 255 255 / 80%);
  font-size: 14px;
  line-height: 1.75;
}
.visual-metrics { display: flex; flex-wrap: wrap; gap: 8px; }
.visual-metrics span {
  padding: 6px 12px;
  border: 1px solid rgb(255 255 255 / 20%);
  border-radius: 999px;
  background: rgb(255 255 255 / 10%);
  font-size: 12px;
  font-weight: 500;
}

.auth-form-panel { padding: 38px 38px 32px; }
.form-copy h2 {
  margin: 0;
  color: var(--text);
  font-size: 26px;
  font-weight: 750;
  letter-spacing: -0.025em;
}
.form-copy p {
  margin: 8px 0 22px;
  color: var(--muted);
  font-size: 13.5px;
  line-height: 1.6;
}
.el-segmented {
  width: 100%;
  margin-bottom: 22px;
  --el-segmented-bg-color: var(--surface-subtle);
  --el-segmented-item-selected-bg-color: var(--surface);
  --el-segmented-item-selected-color: var(--brand-deep);
}
.submit-button {
  width: 100%;
  height: 40px;
  margin-top: 6px;
}

.demo-account {
  margin-top: 24px;
  padding: 13px 14px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface-subtle);
}
.demo-head {
  margin-bottom: 9px;
  color: var(--muted);
  font-size: 12px;
}
.demo-head code {
  padding: 1px 5px;
  border-radius: 5px;
  background: var(--surface);
  color: var(--brand-deep);
  font-weight: 700;
}
.demo-chips {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
}
.demo-chips button {
  padding: 5px 10px;
  border: 1px solid var(--line);
  border-radius: 8px;
  background: var(--surface);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 12px;
  font-weight: 600;
  transition: border-color 0.15s ease, color 0.15s ease, background-color 0.15s ease;
}
.demo-chips button:hover,
.demo-chips button.active {
  border-color: var(--brand);
  background: var(--brand-soft);
  color: var(--brand-deep);
}

@media (max-width: 880px) {
  .auth-shell { grid-template-columns: 1fr; }
  .auth-visual { display: none; }
}
@media (max-width: 520px) {
  .auth-page { padding: 18px 14px; }
  .auth-form-panel { padding: 28px 22px; }
}
</style>
