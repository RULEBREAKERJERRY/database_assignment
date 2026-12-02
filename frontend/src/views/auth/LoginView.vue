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
    <div class="auth-shell">
      <section class="auth-visual">
        <img :src="samplePoster" alt="" />
        <div class="visual-overlay">
          <span class="visual-brand"><AppIcon name="play" :size="16" />光流</span>
          <div>
            <h1>让每一次互动，都被清晰记录</h1>
            <p>浏览、发布、点赞、收藏、关注与行为追溯，在同一个短视频数据系统中完成。</p>
          </div>
          <div class="visual-metrics" aria-hidden="true">
            <span>播放历史</span>
            <span>互动统计</span>
            <span>行为追溯</span>
          </div>
        </div>
      </section>

      <section class="auth-form-panel">
        <div class="form-copy">
          <h2>{{ mode === 'login' ? '欢迎回来' : '创建新账号' }}</h2>
          <p>{{ mode === 'login' ? '继续浏览作品并查看你的互动记录。' : '注册后即可发布作品并参与互动。' }}</p>
        </div>

        <el-segmented
          v-model="mode"
          :options="[{ label: '登录', value: 'login' }, { label: '注册', value: 'register' }]" />

        <el-form label-position="top" @submit.prevent="submit">
          <el-form-item label="账号">
            <el-input v-model="form.username" maxlength="50" placeholder="请输入账号" />
          </el-form-item>
          <el-form-item v-if="mode === 'register'" label="昵称">
            <el-input v-model="form.nickname" maxlength="50" placeholder="公开展示的昵称" />
          </el-form-item>
          <el-form-item label="密码">
            <el-input v-model="form.password" type="password" show-password placeholder="请输入密码" />
          </el-form-item>
          <el-form-item v-if="mode === 'register'" label="个人简介">
            <el-input v-model="form.bio" type="textarea" :rows="3" maxlength="255" placeholder="简单介绍自己（可选）" />
          </el-form-item>
          <el-button type="primary" native-type="submit" :loading="busy" class="submit-button">
            {{ mode === 'login' ? '登录' : '注册并登录' }}
          </el-button>
        </el-form>

        <div class="demo-account">
          <span>演示账号</span>
          <code>admin / Tom / Jerry</code>
          <span>密码均为 password</span>
        </div>
      </section>
    </div>
  </div>
</template>

<style scoped>
.auth-page {
  display: grid;
  min-height: calc(100vh - 125px);
  place-items: center;
  padding: 34px var(--page-gutter);
}
.auth-shell {
  display: grid;
  width: min(980px, 100%);
  overflow: hidden;
  border: 1px solid var(--line);
  border-radius: 22px;
  background: var(--surface);
  grid-template-columns: minmax(0, 1.05fr) 430px;
  box-shadow: 0 20px 60px rgb(24 24 27 / 8%);
}
.auth-visual {
  position: relative;
  min-height: 590px;
  overflow: hidden;
  background: var(--player);
}
.auth-visual img {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  object-fit: cover;
  opacity: .68;
}
.visual-overlay {
  position: absolute;
  inset: 0;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  padding: 34px;
  background: linear-gradient(180deg, rgb(17 17 20 / 22%), rgb(17 17 20 / 76%));
  color: #fff;
}
.visual-brand {
  display: inline-flex;
  width: max-content;
  align-items: center;
  gap: 8px;
  padding: 8px 12px;
  border: 1px solid rgb(255 255 255 / 24%);
  border-radius: 999px;
  background: rgb(255 255 255 / 12%);
  font-weight: 650;
}
.visual-overlay h1 {
  max-width: 430px;
  margin: 0;
  font-size: clamp(30px, 4vw, 46px);
  font-weight: 650;
  letter-spacing: -.035em;
  line-height: 1.16;
}
.visual-overlay p {
  max-width: 390px;
  margin: 16px 0 0;
  color: rgb(255 255 255 / 78%);
  font-size: 14px;
  line-height: 1.8;
}
.visual-metrics { display: flex; flex-wrap: wrap; gap: 8px; }
.visual-metrics span {
  padding: 6px 11px;
  border: 1px solid rgb(255 255 255 / 22%);
  border-radius: 999px;
  background: rgb(255 255 255 / 10%);
  font-size: 12px;
}
.auth-form-panel { padding: 42px 42px 34px; }
.form-copy h2 {
  margin: 0;
  color: var(--text);
  font-size: 29px;
  font-weight: 650;
  letter-spacing: -.025em;
}
.form-copy p {
  margin: 9px 0 26px;
  color: var(--muted);
  font-size: 14px;
  line-height: 1.7;
}
.el-segmented {
  width: 100%;
  margin-bottom: 28px;
  --el-segmented-bg-color: var(--surface-subtle);
  --el-segmented-item-selected-bg-color: var(--surface);
  --el-segmented-item-selected-color: var(--brand);
}
.submit-button { width: 100%; margin-top: 6px; }
.demo-account {
  display: grid;
  gap: 5px;
  margin-top: 30px;
  padding: 14px 16px;
  border-radius: var(--radius-control);
  background: var(--surface-subtle);
  color: var(--muted);
  font-size: 12px;
}
.demo-account code {
  color: var(--text);
  font-family: var(--el-font-family);
  font-size: 13px;
  font-weight: 600;
}
@media (max-width: 850px) {
  .auth-shell { grid-template-columns: 1fr; }
  .auth-visual { display: none; }
}
@media (max-width: 520px) {
  .auth-page { padding: 22px 14px; }
  .auth-form-panel { padding: 30px 24px; }
}
</style>
