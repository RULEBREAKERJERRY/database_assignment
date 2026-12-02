<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import http, { dataOf, requestId } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
import UserAvatar from '../../components/UserAvatar.vue'
import { useAuthStore } from '../../stores/auth'
import type { DataRow, PageResult } from '../../types'

const route = useRoute()
const auth = useAuthStore()

const videoId = Number(route.params.id)
const video = ref<DataRow>({})
const comments = ref<DataRow[]>([])
const commentPage = ref(1)
const commentTotal = ref(0)
const commentPageSize = 20
let commentsRequest = 0
const state = ref({ liked: false, favorited: false })
const following = ref(false)
const content = ref('')
const likeBusy = ref(false)
const favoriteBusy = ref(false)
const shareBusy = ref(false)
const followBusy = ref(false)
const commentBusy = ref(false)
const deletingCommentId = ref<number | null>(null)

const value = (camel: string, snake: string) => video.value[camel] ?? video.value[snake] ?? 0
const authorId = computed(() => Number(value('authorId', 'author_id')))
const authorName = computed(() => String(value('authorName', 'author_name') || '未知作者'))
const categoryName = computed(() => String(value('categoryName', 'category_name') || '未分类'))
const publishedAt = computed(() => {
  const raw = video.value.publishedAt || video.value.published_at
  return raw ? String(raw).replace('T', ' ').slice(0, 16) : ''
})
const commentTime = (item: DataRow) => String(item.createdAt || item.created_at || '').replace('T', ' ').slice(0, 16)

async function load() {
  video.value = dataOf(await http.get(`/videos/${videoId}`))
  await loadComments()
  if (auth.loggedIn) {
    state.value = dataOf(await http.get(`/videos/${videoId}/interaction-state`))
    if (authorId.value !== auth.user?.userId) {
      following.value = dataOf<{ following: boolean }>(
        await http.get(`/follows/${authorId.value}/state`)
      ).following
    }
  }
}

async function onPlay() {
  if (!auth.loggedIn) return
  await http.post(`/videos/${videoId}/play`, null, { headers: { 'Idempotency-Key': requestId() } })
  await loadStats()
}

async function toggleLike() {
  likeBusy.value = true
  try {
    const config = { headers: { 'Idempotency-Key': requestId() } }
    if (state.value.liked) await http.delete(`/videos/${videoId}/like`, config)
    else await http.post(`/videos/${videoId}/like`, null, config)
    state.value.liked = !state.value.liked
    await loadStats()
  } finally {
    likeBusy.value = false
  }
}

async function toggleFavorite() {
  favoriteBusy.value = true
  try {
    const config = { headers: { 'Idempotency-Key': requestId() } }
    if (state.value.favorited) await http.delete(`/videos/${videoId}/favorite`, config)
    else await http.post(`/videos/${videoId}/favorite`, null, config)
    state.value.favorited = !state.value.favorited
    await loadStats()
  } finally {
    favoriteBusy.value = false
  }
}

async function share() {
  shareBusy.value = true
  try {
    await http.post(`/videos/${videoId}/share`, null, { headers: { 'Idempotency-Key': requestId() } })
    ElMessage.success('已加入我的转发记录')
    await loadStats()
  } finally {
    shareBusy.value = false
  }
}

async function toggleFollow() {
  followBusy.value = true
  try {
    const config = { headers: { 'Idempotency-Key': requestId() } }
    if (following.value) await http.delete(`/follows/${authorId.value}`, config)
    else await http.post(`/follows/${authorId.value}`, null, config)
    following.value = !following.value
  } finally {
    followBusy.value = false
  }
}

async function addComment() {
  if (!content.value.trim()) return
  commentBusy.value = true
  try {
    await http.post(`/videos/${videoId}/comments`, { content: content.value })
    content.value = ''
    ElMessage.success('评论成功')
    await loadComments(1)
    await loadStats()
  } finally {
    commentBusy.value = false
  }
}

async function deleteComment(id: number) {
  deletingCommentId.value = id
  try {
    await http.delete(`/comments/${id}`)
    await loadComments()
    await loadStats()
  } finally {
    deletingCommentId.value = null
  }
}

async function loadComments(page = commentPage.value) {
  const request = ++commentsRequest
  const result = dataOf<PageResult<DataRow>>(await http.get(`/videos/${videoId}/comments`, {
    params: { page, size: commentPageSize }
  }))
  if (request !== commentsRequest) return

  const lastPage = Math.max(1, Math.ceil(result.total / commentPageSize))
  if (result.total > 0 && page > lastPage) {
    await loadComments(lastPage)
    return
  }

  comments.value = result.items
  commentTotal.value = result.total
  commentPage.value = result.total ? result.page : 1
}

async function loadStats() {
  Object.assign(video.value, dataOf(await http.get(`/videos/${videoId}/statistics`)))
}

function requireLogin() {
  if (!auth.loggedIn) {
    ElMessage.warning('请先登录')
    return false
  }
  return true
}

onMounted(load)
</script>

<template>
  <div class="page detail-page">
    <div class="player-shell">
      <video
        v-if="video.filePath || video.file_path"
        :src="video.filePath || video.file_path"
        controls
        @play="onPlay" />
    </div>

    <div class="detail-layout">
      <section class="content-column">
        <div class="video-meta">
          <div class="title-block">
            <span class="category-pill">{{ categoryName }}</span>
            <h1>{{ video.title }}</h1>
            <div class="meta-line">
              <span><AppIcon name="eye" :size="15" />{{ value('playCount', 'play_count') }} 播放</span>
              <span><AppIcon name="users" :size="15" />{{ value('uniqueViewerCount', 'unique_viewer_count') }} 观众</span>
              <time v-if="publishedAt"><AppIcon name="clock" :size="15" />{{ publishedAt }}</time>
            </div>
          </div>

          <div class="action-row">
            <button
              class="interaction-button"
              :class="{ active: state.liked }"
              :disabled="likeBusy"
              @click="requireLogin() && toggleLike()">
              <AppIcon :name="state.liked ? 'heart-filled' : 'heart'" :size="17" />
              <span>{{ value('currentLikeCount', 'current_like_count') }}</span>
            </button>
            <button
              class="interaction-button"
              :class="{ active: state.favorited }"
              :disabled="favoriteBusy"
              @click="requireLogin() && toggleFavorite()">
              <AppIcon :name="state.favorited ? 'star-filled' : 'star'" :size="17" />
              <span>{{ value('currentFavoriteCount', 'current_favorite_count') }}</span>
            </button>
            <button
              class="interaction-button"
              :disabled="shareBusy"
              @click="requireLogin() && share()">
              <AppIcon name="share" :size="17" />
              <span>{{ value('shareCount', 'share_count') }}</span>
            </button>
          </div>
        </div>

        <p class="description">{{ video.description || '作者没有填写作品简介。' }}</p>

        <section class="comments-section">
          <div class="section-heading">
            <h2>评论</h2>
            <span>{{ value('validCommentCount', 'valid_comment_count') }} 条</span>
          </div>

          <form v-if="auth.loggedIn" class="comment-form" @submit.prevent="addComment">
            <UserAvatar :name="auth.user?.nickname" :size="36" />
            <el-input
              v-model="content"
              maxlength="1000"
              placeholder="友善评论，温暖交流"
              @keyup.enter="addComment" />
            <el-button type="primary" :loading="commentBusy" native-type="submit">发表</el-button>
          </form>

          <div v-if="comments.length" class="comment-list">
            <article v-for="item in comments" :key="item.id" class="comment-item">
              <UserAvatar :name="item.authorName || item.author_name" :size="36" />
              <div class="comment-main">
                <div class="comment-head">
                  <strong>{{ item.authorName || item.author_name }}</strong>
                  <time>{{ commentTime(item) }}</time>
                </div>
                <p>{{ item.content }}</p>
              </div>
              <el-button
                v-if="auth.loggedIn && (item.userId ?? item.user_id) === auth.user?.userId"
                text
                type="danger"
                :loading="deletingCommentId === item.id"
                @click="deleteComment(item.id)">
                删除
              </el-button>
            </article>
          </div>
          <EmptyState v-else icon="comment" title="还没有评论" description="成为第一个留下想法的人。" />

          <el-pagination
            v-if="commentTotal > commentPageSize"
            background
            layout="total, prev, pager, next"
            :total="commentTotal"
            :page-size="commentPageSize"
            :current-page="commentPage"
            @update:current-page="loadComments" />
        </section>
      </section>

      <aside class="author-panel">
        <UserAvatar :name="authorName" :size="62" />
        <div class="author-copy">
          <router-link :to="`/users/${authorId}`">{{ authorName }}</router-link>
          <span>作品作者</span>
        </div>
        <el-button
          v-if="auth.loggedIn && authorId !== auth.user?.userId"
          :type="following ? 'default' : 'primary'"
          :loading="followBusy"
          @click="toggleFollow">
          {{ following ? '已关注' : '关注作者' }}
        </el-button>
        <router-link :to="`/?authorId=${authorId}`" class="more-link">查看 TA 的更多作品</router-link>
      </aside>
    </div>
  </div>
</template>

<style scoped>
.detail-page { max-width: calc(1180px + (2 * var(--page-gutter))); }
.player-shell {
  overflow: hidden;
  border-radius: 18px;
  background: var(--player);
  aspect-ratio: 16 / 9;
  box-shadow: 0 18px 45px rgb(17 17 20 / 14%);
}
video { display: block; width: 100%; height: 100%; }
.detail-layout {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 290px;
  gap: 28px;
  align-items: start;
  margin-top: 26px;
}
.content-column { min-width: 0; }
.video-meta {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 24px;
}
.title-block { min-width: 0; }
.category-pill {
  display: inline-flex;
  padding: 3px 9px;
  border-radius: 999px;
  background: var(--brand-soft);
  color: var(--brand-deep);
  font-size: 12px;
  font-weight: 600;
}
h1 {
  margin: 10px 0 10px;
  color: var(--text);
  font-size: clamp(24px, 3vw, 32px);
  font-weight: 650;
  letter-spacing: -.02em;
  line-height: 1.3;
  overflow-wrap: anywhere;
}
.meta-line {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 18px;
  color: var(--muted);
  font-size: 13px;
  font-variant-numeric: tabular-nums;
}
.meta-line span,
.meta-line time {
  display: inline-flex;
  align-items: center;
  gap: 6px;
}
.action-row { display: flex; flex: none; gap: 8px; }
.interaction-button {
  display: inline-flex;
  min-width: 68px;
  height: 38px;
  align-items: center;
  justify-content: center;
  gap: 6px;
  padding: 0 13px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: var(--surface);
  color: var(--text-secondary);
  cursor: pointer;
  font-weight: 600;
  font-variant-numeric: tabular-nums;
  transition: border-color .16s ease, background-color .16s ease, color .16s ease;
}
.interaction-button:hover { border-color: var(--brand); color: var(--brand); }
.interaction-button.active {
  border-color: var(--brand);
  background: var(--brand-soft);
  color: var(--brand);
}
.interaction-button:disabled { cursor: wait; opacity: .65; }
.description {
  max-width: 760px;
  margin: 18px 0 30px;
  color: var(--text-secondary);
  font-size: 14px;
  line-height: 1.8;
  overflow-wrap: anywhere;
}
.comments-section {
  padding-top: 24px;
  border-top: 1px solid var(--line);
}
.section-heading {
  display: flex;
  align-items: baseline;
  gap: 9px;
  margin-bottom: 20px;
}
.section-heading h2 { margin: 0; font-size: 19px; font-weight: 650; }
.section-heading span { color: var(--muted); font-size: 13px; }
.comment-form {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr) auto;
  gap: 10px;
  align-items: center;
  margin-bottom: 26px;
}
.comment-list { display: flex; flex-direction: column; }
.comment-item {
  display: flex;
  align-items: flex-start;
  gap: 12px;
  padding: 18px 0;
  border-top: 1px solid var(--line);
}
.comment-main { min-width: 0; flex: 1; }
.comment-head {
  display: flex;
  align-items: baseline;
  gap: 10px;
}
.comment-head strong { color: var(--text); font-size: 13px; }
.comment-head time { color: var(--muted-light); font-size: 12px; }
.comment-main p {
  margin: 6px 0 0;
  color: var(--text-secondary);
  font-size: 14px;
  line-height: 1.7;
  overflow-wrap: anywhere;
}
.author-panel {
  position: sticky;
  top: 94px;
  display: grid;
  justify-items: center;
  gap: 14px;
  padding: 28px 22px;
  border: 1px solid var(--line);
  border-radius: var(--radius-panel);
  background: var(--surface);
  text-align: center;
}
.author-copy { display: grid; gap: 4px; }
.author-copy a {
  color: var(--text);
  font-size: 18px;
  font-weight: 650;
}
.author-copy a:hover { color: var(--brand); }
.author-copy span { color: var(--muted); font-size: 12px; }
.more-link {
  color: var(--brand);
  font-size: 13px;
  font-weight: 500;
}
.more-link:hover { color: var(--brand-deep); }
.el-pagination { margin-top: 24px; }
@media (max-width: 900px) {
  .detail-layout { grid-template-columns: 1fr; }
  .author-panel { position: static; grid-row: 1; }
}
@media (max-width: 640px) {
  .video-meta { flex-direction: column; }
  .action-row { width: 100%; }
  .interaction-button { flex: 1; min-width: 0; }
  .comment-form { grid-template-columns: auto 1fr; }
  .comment-form .el-button { grid-column: 2; justify-self: end; }
  .player-shell { border-radius: 12px; }
}
</style>
