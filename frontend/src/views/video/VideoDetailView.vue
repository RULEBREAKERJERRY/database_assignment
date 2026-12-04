<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import http, { dataOf, requestId } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
import InfiniteScrollSentinel from '../../components/InfiniteScrollSentinel.vue'
import UserAvatar from '../../components/UserAvatar.vue'
import VideoCover from '../../components/VideoCover.vue'
import { useAuthStore } from '../../stores/auth'
import type { DataRow, PageResult } from '../../types'

const route = useRoute()
const auth = useAuthStore()

const videoId = computed(() => Number(route.params.id))
const video = ref<DataRow>({})
const player = ref<HTMLVideoElement | null>(null)
const playback = new WeakMap<HTMLVideoElement, { key: string; pending: boolean; recorded: boolean }>()
const soughtToEnd = new WeakSet<HTMLVideoElement>()
let detailRequest = 0
const authorProfile = ref<DataRow>({})
const authorStats = ref<DataRow>({})
const relatedVideos = ref<DataRow[]>([])
const comments = ref<DataRow[]>([])
const commentPage = ref(1)
const commentTotal = ref(0)
const commentsLoading = ref(false)
const commentsReachedEnd = ref(false)
const commentPageSize = 20
let commentsRequest = 0
const hasMoreComments = computed(() => !commentsReachedEnd.value && comments.value.length < commentTotal.value)

const state = ref({ liked: false, favorited: false })
const following = ref(false)
const content = ref('')
const likeBusy = ref(false)
const favoriteBusy = ref(false)
const shareBusy = ref(false)
const followBusy = ref(false)
const commentBusy = ref(false)
let commentSubmission: { videoId: number; userId: number | undefined; content: string; key: string } | undefined
const deletingCommentId = ref<number | null>(null)

const value = (camel: string, snake: string) => video.value[camel] ?? video.value[snake] ?? 0
const getRow = (row: DataRow, camel: string, snake: string) => row[camel] ?? row[snake] ?? 0
const authorId = computed(() => Number(value('authorId', 'author_id')))
const authorName = computed(() => String(value('authorName', 'author_name') || '未知作者'))
const categoryId = computed(() => Number(value('categoryId', 'category_id') || 0))
const categoryName = computed(() => String(value('categoryName', 'category_name') || '未分类'))
const publishedAt = computed(() => {
  const raw = video.value.publishedAt || video.value.published_at
  return raw ? String(raw).replace('T', ' ').slice(0, 16) : ''
})
const commentTime = (item: DataRow) => String(item.createdAt || item.created_at || '').replace('T', ' ').slice(0, 16)

async function load() {
  const id = videoId.value
  const request = ++detailRequest
  if (!id) return
  state.value = { liked: false, favorited: false }
  following.value = false

  const detail = dataOf<DataRow>(await http.get(`/videos/${id}`))
  if (request !== detailRequest || id !== videoId.value) return
  video.value = detail
  await Promise.all([
    loadComments(),
    loadAuthorAndRelated()
  ])

  if (auth.loggedIn) {
    state.value = dataOf(await http.get(`/videos/${id}/interaction-state`))
    if (authorId.value && authorId.value !== auth.user?.userId) {
      following.value = dataOf<{ following: boolean }>(
        await http.get(`/follows/${authorId.value}/state`)
      ).following
    }
  }
}

async function loadAuthorAndRelated() {
  const tasks: Promise<void>[] = []
  if (authorId.value) {
    tasks.push(
      http.get(`/users/${authorId.value}`).then(r => { authorProfile.value = dataOf(r) }).catch(() => {}),
      http.get(`/users/${authorId.value}/statistics`).then(r => { authorStats.value = dataOf(r) }).catch(() => {})
    )
  }
  tasks.push(
    http.get('/videos', { params: { size: 12 } }).then(r => {
      const all = dataOf<PageResult<DataRow>>(r).items.filter(v => Number(v.id) !== videoId.value)
      all.sort((a, b) => {
        const sameA = Number(getRow(a, 'categoryId', 'category_id')) === categoryId.value ? 1 : 0
        const sameB = Number(getRow(b, 'categoryId', 'category_id')) === categoryId.value ? 1 : 0
        if (sameA !== sameB) return sameB - sameA
        return Number(getRow(b, 'playCount', 'play_count')) - Number(getRow(a, 'playCount', 'play_count'))
      })
      relatedVideos.value = all.slice(0, 6)
    }).catch(() => {})
  )
  await Promise.all(tasks)
}

async function onPlaying(event: Event) {
  const media = event.currentTarget as HTMLVideoElement
  const id = Number(media.dataset.videoId)
  if (!auth.loggedIn || media !== player.value || id !== videoId.value || media.seeking) return

  let session = playback.get(media)
  if (!session) {
    session = { key: requestId(), pending: false, recorded: false }
    playback.set(media, session)
  }
  if (session.pending || session.recorded) return
  session.pending = true
  try {
    await http.post(`/videos/${id}/play`, null, { headers: { 'Idempotency-Key': session.key } })
    session.recorded = true
    await loadStats(id)
  } finally {
    session.pending = false
  }
}

function onSeeking(event: Event) {
  const media = event.currentTarget as HTMLVideoElement
  if (media.currentTime >= media.duration) soughtToEnd.add(media)
  else soughtToEnd.delete(media)
}

function onPlaybackEnded(event: Event) {
  const media = event.currentTarget as HTMLVideoElement
  if (!soughtToEnd.has(media)) playback.delete(media)
}

async function toggleLike() {
  likeBusy.value = true
  try {
    const config = { headers: { 'Idempotency-Key': requestId() } }
    if (state.value.liked) await http.delete(`/videos/${videoId.value}/like`, config)
    else await http.post(`/videos/${videoId.value}/like`, null, config)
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
    if (state.value.favorited) await http.delete(`/videos/${videoId.value}/favorite`, config)
    else await http.post(`/videos/${videoId.value}/favorite`, null, config)
    state.value.favorited = !state.value.favorited
    await loadStats()
  } finally {
    favoriteBusy.value = false
  }
}

async function share() {
  shareBusy.value = true
  try {
    await http.post(`/videos/${videoId.value}/share`, null, { headers: { 'Idempotency-Key': requestId() } })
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
    authorStats.value = dataOf(await http.get(`/users/${authorId.value}/statistics`))
  } finally {
    followBusy.value = false
  }
}

async function addComment() {
  const submittedContent = content.value.trim()
  const id = videoId.value
  const userId = auth.user?.userId
  if (commentBusy.value || !submittedContent || Number(video.value.id) !== id) return
  if (commentSubmission?.videoId !== id || commentSubmission.userId !== userId
      || commentSubmission.content !== submittedContent) {
    commentSubmission = { videoId: id, userId, content: submittedContent, key: requestId() }
  }
  commentBusy.value = true
  try {
    await http.post(`/videos/${id}/comments`, { content: submittedContent }, {
      headers: { 'Idempotency-Key': commentSubmission.key }
    })
    commentSubmission = undefined
    if (id !== videoId.value) return
    if (content.value.trim() === submittedContent) content.value = ''
    ElMessage.success('评论发表成功')
    await loadComments()
    await loadStats(id)
  } finally {
    commentBusy.value = false
  }
}

async function deleteComment(id: number) {
  deletingCommentId.value = id
  try {
    await http.delete(`/comments/${id}`)
    comments.value = comments.value.filter(item => item.id !== id)
    commentTotal.value = Math.max(0, commentTotal.value - 1)
    if (!comments.value.length && commentTotal.value > 0) {
      await loadComments()
    }
    await loadStats()
  } finally {
    deletingCommentId.value = null
  }
}

async function loadComments() {
  const request = ++commentsRequest
  commentPage.value = 1
  commentsReachedEnd.value = false
  commentsLoading.value = true
  try {
    const result = dataOf<PageResult<DataRow>>(await http.get(`/videos/${videoId.value}/comments`, {
      params: { page: 1, size: commentPageSize }
    }))
    if (request !== commentsRequest) return
    comments.value = result.items
    commentTotal.value = result.total
    commentsReachedEnd.value = result.items.length < commentPageSize || comments.value.length >= result.total
  } finally {
    if (request === commentsRequest) commentsLoading.value = false
  }
}

async function loadMoreComments() {
  if (commentsLoading.value || !hasMoreComments.value) return
  const request = ++commentsRequest
  const nextPage = commentPage.value + 1
  commentsLoading.value = true
  try {
    const result = dataOf<PageResult<DataRow>>(await http.get(`/videos/${videoId.value}/comments`, {
      params: { page: nextPage, size: commentPageSize }
    }))
    if (request !== commentsRequest) return
    const seen = new Set(comments.value.map(item => item.id))
    const fresh = result.items.filter(item => !seen.has(item.id))
    comments.value = [...comments.value, ...fresh]
    commentPage.value = nextPage
    commentTotal.value = result.total
    if (result.items.length < commentPageSize || fresh.length === 0 || comments.value.length >= result.total) {
      commentsReachedEnd.value = true
    }
  } finally {
    if (request === commentsRequest) commentsLoading.value = false
  }
}

async function loadStats(id = videoId.value) {
  if (id !== videoId.value || Number(video.value.id) !== id) return
  const detail = video.value
  const stats = dataOf(await http.get(`/videos/${id}/statistics`))
  if (id === videoId.value && video.value === detail) Object.assign(detail, stats)
}

function requireLogin() {
  if (!auth.loggedIn) {
    auth.openAuth('login')
    return false
  }
  return true
}

onMounted(load)
watch(() => auth.user?.userId, uid => {
  if (uid) load()
})
watch(videoId, () => {
  video.value = {}
  content.value = ''
  commentsRequest++
  window.scrollTo({ top: 0, behavior: 'smooth' })
  load()
})
</script>

<template>
  <div class="page detail-page">
    <div class="cinema-grid">
      <!-- Left Column: Title + Cinema Player + Action Bar + Description + Comments -->
      <section class="stage-column">
        <header class="video-heading">
          <div class="heading-top">
            <router-link to="/" class="back-pill">发现广场</router-link>
            <span class="category-pill">{{ categoryName }}</span>
          </div>
          <h1>{{ video.title || '加载中…' }}</h1>
          <div class="telemetry-strip">
            <span><AppIcon name="eye" :size="15" />{{ value('playCount', 'play_count') }} 次播放</span>
            <span><AppIcon name="users" :size="15" />{{ value('uniqueViewerCount', 'unique_viewer_count') }} 观看人数</span>
            <span><AppIcon name="comment" :size="15" />{{ value('validCommentCount', 'valid_comment_count') }} 条评论</span>
            <time v-if="publishedAt"><AppIcon name="clock" :size="15" />{{ publishedAt }}</time>
          </div>
        </header>

        <div class="player-shell">
          <video
            v-if="Number(video.id) === videoId && (video.filePath || video.file_path)"
            ref="player"
            :key="video.id"
            :data-video-id="video.id"
            :src="video.filePath || video.file_path"
            :poster="video.coverPath ?? video.cover_path"
            controls
            playsinline
            @playing="onPlaying"
            @seeking="onSeeking"
            @ended="onPlaybackEnded" />
        </div>

        <!-- teriteri-client Triple Action Bar -->
        <div class="action-bar-card">
          <div class="action-buttons">
            <button
              type="button"
              class="action-pill"
              :class="{ active: state.liked }"
              :disabled="likeBusy"
              @click="requireLogin() && toggleLike()">
              <AppIcon :name="state.liked ? 'heart-filled' : 'heart'" :size="18" />
              <span>点赞</span>
              <b>{{ value('currentLikeCount', 'current_like_count') }}</b>
            </button>

            <button
              type="button"
              class="action-pill fav"
              :class="{ active: state.favorited }"
              :disabled="favoriteBusy"
              @click="requireLogin() && toggleFavorite()">
              <AppIcon :name="state.favorited ? 'star-filled' : 'star'" :size="18" />
              <span>收藏</span>
              <b>{{ value('currentFavoriteCount', 'current_favorite_count') }}</b>
            </button>

            <button
              type="button"
              class="action-pill share"
              :disabled="shareBusy"
              @click="requireLogin() && share()">
              <AppIcon name="share" :size="18" />
              <span>转发</span>
              <b>{{ value('shareCount', 'share_count') }}</b>
            </button>
          </div>

        </div>

        <div class="description-box">
          <p>{{ video.description || '作者暂未填写作品简介。' }}</p>
        </div>

        <!-- Comments Panel -->
        <section class="panel comments-panel">
          <div class="section-heading">
            <h2>评论交流</h2>
            <span class="count-badge">{{ value('validCommentCount', 'valid_comment_count') }}</span>
          </div>

          <form v-if="auth.loggedIn" class="comment-composer" @submit.prevent="addComment">
            <UserAvatar :name="auth.user?.nickname" :size="38" />
            <el-input
              v-model="content"
              maxlength="1000"
              placeholder="发一条友善的评论，分享你的观察…"
              @keyup.enter="addComment" />
            <el-button type="primary" :loading="commentBusy" native-type="submit">发布评论</el-button>
          </form>
          <div v-else class="login-prompt">
            <span>登录后即可参与点赞、收藏与评论互动</span>
            <a :href="`/login?redirect=/videos/${videoId}`" @click.prevent="auth.openAuth('login')">去登录</a>
          </div>

          <div v-if="comments.length" class="comment-list">
            <article v-for="item in comments" :key="item.id" class="comment-item">
              <router-link :to="`/users/${item.userId ?? item.user_id}`">
                <UserAvatar :name="item.authorName || item.author_name" :size="38" />
              </router-link>
              <div class="comment-main">
                <div class="comment-head">
                  <router-link :to="`/users/${item.userId ?? item.user_id}`" class="comment-author">
                    {{ item.authorName || item.author_name }}
                  </router-link>
                  <time>{{ commentTime(item) }}</time>
                </div>
                <p>{{ item.content }}</p>
              </div>
              <el-button
                v-if="auth.loggedIn && (item.userId ?? item.user_id) === auth.user?.userId"
                text
                size="small"
                type="danger"
                :loading="deletingCommentId === item.id"
                @click="deleteComment(item.id)">
                删除
              </el-button>
            </article>
          </div>
          <EmptyState v-else-if="!commentsLoading" icon="comment" title="还没有评论" description="成为第一个留下想法的人吧。" />

          <InfiniteScrollSentinel
            :has-more="hasMoreComments"
            :loading="commentsLoading"
            :count="comments.length"
            end-text="没有更多评论了"
            @load-more="loadMoreComments" />
        </section>
      </section>

      <!-- Right Column: Creator Card + Related Videos Up-Next Rail -->
      <aside class="side-rail">
        <div class="panel creator-card">
          <div class="creator-top">
            <router-link :to="`/users/${authorId}`">
              <UserAvatar :name="authorName" :size="52" />
            </router-link>
            <div class="creator-meta">
              <router-link :to="`/users/${authorId}`" class="creator-name">{{ authorName }}</router-link>
              <p>{{ authorProfile.bio || '用镜头记录日常片刻' }}</p>
            </div>
          </div>

          <div class="creator-stats">
            <div>
              <b>{{ getRow(authorStats, 'followerCount', 'follower_count') }}</b>
              <span>粉丝</span>
            </div>
            <div>
              <b>{{ getRow(authorStats, 'receivedLikeCount', 'received_like_count') }}</b>
              <span>获赞</span>
            </div>
            <div>
              <b>{{ getRow(authorStats, 'receivedPlayCount', 'received_play_count') }}</b>
              <span>总播放</span>
            </div>
          </div>

          <div class="creator-actions">
            <el-button
              v-if="auth.loggedIn && authorId && authorId !== auth.user?.userId"
              :type="following ? 'default' : 'primary'"
              :loading="followBusy"
              class="follow-btn"
              @click="toggleFollow">
              <AppIcon v-if="!following" name="plus" :size="14" />
              {{ following ? '已关注' : '关注作者' }}
            </el-button>
            <router-link :to="`/users/${authorId}`" class="space-link">
              个人空间
            </router-link>
          </div>
        </div>

        <div v-if="relatedVideos.length" class="panel upnext-card">
          <div class="upnext-header">
            <h3>接下来播放</h3>
            <router-link :to="`/?authorId=${authorId}`">更多作品</router-link>
          </div>

          <div class="upnext-list">
            <router-link
              v-for="item in relatedVideos"
              :key="item.id"
              :to="`/videos/${item.id}`"
              class="upnext-item">
              <div class="upnext-thumb">
                <VideoCover :file-path="item.filePath ?? item.file_path" :cover-path="item.coverPath ?? item.cover_path" />
                <span>{{ getRow(item, 'categoryName', 'category_name') }}</span>
              </div>
              <div class="upnext-info">
                <h4>{{ item.title }}</h4>
                <small>{{ getRow(item, 'authorName', 'author_name') }}</small>
                <div class="upnext-metrics">
                  <span><AppIcon name="eye" :size="12" />{{ getRow(item, 'playCount', 'play_count') }}</span>
                  <span><AppIcon name="heart" :size="12" />{{ getRow(item, 'currentLikeCount', 'current_like_count') }}</span>
                </div>
              </div>
            </router-link>
          </div>
        </div>
      </aside>
    </div>
  </div>
</template>

<style scoped>
.detail-page { padding-top: 20px; }

.cinema-grid {
  display: grid;
  grid-template-columns: minmax(0, 1fr) 348px;
  gap: 22px;
  align-items: start;
}

.stage-column { min-width: 0; }

.video-heading { margin-bottom: 14px; }
.heading-top {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 8px;
}
.back-pill {
  padding: 3px 10px;
  border-radius: 999px;
  background: var(--surface-subtle);
  color: var(--muted);
  font-size: 12px;
  font-weight: 600;
  transition: color 0.15s ease, background-color 0.15s ease;
}
.back-pill:hover {
  background: var(--brand-soft);
  color: var(--brand-deep);
}
.category-pill {
  padding: 3px 10px;
  border-radius: 999px;
  background: var(--brand-soft);
  color: var(--brand-deep);
  font-size: 12px;
  font-weight: 650;
}
h1 {
  margin: 0;
  color: var(--text);
  font-size: clamp(20px, 2.3vw, 25px);
  font-weight: 750;
  letter-spacing: -0.02em;
  line-height: 1.32;
  overflow-wrap: anywhere;
}
.telemetry-strip {
  display: flex;
  flex-wrap: wrap;
  gap: 8px 18px;
  margin-top: 9px;
  color: var(--muted);
  font-size: 13px;
  font-variant-numeric: tabular-nums;
}
.telemetry-strip span,
.telemetry-strip time {
  display: inline-flex;
  align-items: center;
  gap: 5px;
}

.player-shell {
  overflow: hidden;
  border-radius: 16px;
  background: #07090e;
  aspect-ratio: 16 / 9;
  box-shadow: 0 20px 44px -10px rgb(15 23 42 / 24%);
}
video {
  display: block;
  width: 100%;
  height: 100%;
}

/* Action Bar */
.action-bar-card {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
  margin-top: 14px;
  padding: 12px 16px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  box-shadow: var(--shadow-xs);
}
.action-buttons {
  display: flex;
  flex-wrap: wrap;
  gap: 10px;
}
.action-pill {
  display: inline-flex;
  height: 40px;
  align-items: center;
  gap: 7px;
  padding: 0 16px;
  border: 1px solid var(--line);
  border-radius: 999px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 13.5px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
  transition: transform 0.15s ease, background-color 0.16s ease, border-color 0.16s ease, color 0.16s ease;
}
.action-pill b { font-weight: 750; }
.action-pill:hover {
  transform: translateY(-1px);
  border-color: var(--brand);
  background: var(--brand-soft);
  color: var(--brand-deep);
}
.action-pill.active {
  border-color: var(--brand);
  background: var(--brand);
  color: var(--on-brand-fill);
  box-shadow: 0 6px 14px var(--brand-glow);
}
.action-pill.fav.active {
  border-color: #f59e0b;
  background: #f59e0b;
  box-shadow: 0 6px 14px rgb(245 158 11 / 26%);
}
.action-pill:disabled { cursor: wait; opacity: 0.65; }

.description-box {
  margin: 14px 0 18px;
  padding: 15px 18px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
}
.description-box p {
  margin: 0;
  color: var(--text-secondary);
  font-size: 14px;
  line-height: 1.75;
  overflow-wrap: anywhere;
}

/* Comments */
.comments-panel { padding: 22px; }
.section-heading {
  display: flex;
  align-items: center;
  gap: 8px;
  margin-bottom: 18px;
}
.section-heading h2 { margin: 0; font-size: 17px; font-weight: 700; }
.count-badge {
  padding: 2px 9px;
  border-radius: 999px;
  background: var(--surface-subtle);
  color: var(--muted);
  font-size: 12px;
  font-weight: 650;
}

.comment-composer {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr) auto;
  gap: 10px;
  align-items: center;
  margin-bottom: 22px;
  padding: 12px;
  border-radius: var(--radius-card);
  background: var(--surface-subtle);
}
.login-prompt {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 20px;
  padding: 13px 16px;
  border-radius: var(--radius-control);
  background: var(--surface-subtle);
  color: var(--muted);
  font-size: 13px;
}
.login-prompt a {
  padding: 5px 13px;
  border-radius: 999px;
  background: var(--brand);
  color: #fff;
  font-size: 12.5px;
  font-weight: 650;
}

.comment-list { display: flex; flex-direction: column; }
.comment-item {
  display: flex;
  align-items: flex-start;
  gap: 12px;
  padding: 16px 0;
  border-top: 1px solid var(--line);
}
.comment-main { min-width: 0; flex: 1; }
.comment-head {
  display: flex;
  align-items: baseline;
  gap: 10px;
}
.comment-author {
  color: var(--text);
  font-size: 13.5px;
  font-weight: 650;
}
.comment-author:hover { color: var(--brand-deep); }
.comment-head time { color: var(--muted-light); font-size: 12px; }
.comment-main p {
  margin: 6px 0 0;
  color: var(--text-secondary);
  font-size: 14px;
  line-height: 1.65;
  overflow-wrap: anywhere;
}

/* Right Side Rail */
.side-rail {
  position: sticky;
  top: 84px;
  display: grid;
  gap: 16px;
}
.creator-card { padding: 18px; }
.creator-top {
  display: flex;
  align-items: center;
  gap: 12px;
}
.creator-meta { min-width: 0; flex: 1; }
.creator-name {
  display: block;
  overflow: hidden;
  color: var(--text);
  font-size: 16px;
  font-weight: 700;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.creator-name:hover { color: var(--brand-deep); }
.creator-meta p {
  margin: 4px 0 0;
  color: var(--muted);
  font-size: 12.5px;
  line-height: 1.45;
  display: -webkit-box;
  overflow: hidden;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
}

.creator-stats {
  display: grid;
  grid-template-columns: repeat(3, 1fr);
  gap: 8px;
  margin: 14px 0;
  padding: 10px 8px;
  border-radius: 11px;
  background: var(--surface-subtle);
  text-align: center;
}
.creator-stats b {
  display: block;
  color: var(--text);
  font-size: 15px;
  font-weight: 750;
  font-variant-numeric: tabular-nums;
}
.creator-stats span {
  color: var(--muted);
  font-size: 11px;
}

.creator-actions {
  display: flex;
  gap: 8px;
}
.follow-btn { flex: 1; }
.space-link {
  display: inline-flex;
  height: 36px;
  flex: 1;
  align-items: center;
  justify-content: center;
  border: 1px solid var(--line);
  border-radius: var(--radius-control);
  background: var(--surface);
  color: var(--text-secondary);
  font-size: 13px;
  font-weight: 600;
  transition: border-color 0.15s ease, color 0.15s ease;
}
.space-link:hover {
  border-color: var(--brand);
  color: var(--brand-deep);
}

/* Up-Next Related Rail */
.upnext-card { padding: 16px; }
.upnext-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 12px;
}
.upnext-header h3 { margin: 0; font-size: 15px; font-weight: 700; }
.upnext-header a {
  color: var(--brand-deep);
  font-size: 12px;
  font-weight: 600;
}

.upnext-list {
  display: grid;
  gap: 11px;
}
.upnext-item {
  display: grid;
  grid-template-columns: 132px minmax(0, 1fr);
  gap: 10px;
  align-items: center;
  padding: 5px;
  border-radius: 10px;
  transition: background-color 0.15s ease;
}
.upnext-item:hover { background: var(--surface-subtle); }
.upnext-thumb {
  position: relative;
  aspect-ratio: 16 / 9;
  overflow: hidden;
  border-radius: 8px;
  background: var(--player);
}
.upnext-thumb span {
  position: absolute;
  right: 5px;
  bottom: 5px;
  padding: 1px 6px;
  border-radius: 6px;
  background: rgb(11 14 20 / 74%);
  color: #fff;
  font-size: 10px;
  font-weight: 600;
}
.upnext-info { min-width: 0; }
.upnext-info h4 {
  margin: 0;
  color: var(--text);
  font-size: 13px;
  font-weight: 600;
  line-height: 1.35;
  display: -webkit-box;
  overflow: hidden;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
}
.upnext-item:hover .upnext-info h4 { color: var(--brand-deep); }
.upnext-info small {
  display: block;
  margin-top: 4px;
  color: var(--muted);
  font-size: 11.5px;
}
.upnext-metrics {
  display: flex;
  gap: 10px;
  margin-top: 4px;
  color: var(--muted-light);
  font-size: 11px;
  font-variant-numeric: tabular-nums;
}
.upnext-metrics span {
  display: inline-flex;
  align-items: center;
  gap: 3px;
}

@media (max-width: 1040px) {
  .cinema-grid { grid-template-columns: 1fr; }
  .side-rail { position: static; }
}
@media (max-width: 640px) {
  .action-buttons { width: 100%; }
  .action-pill { flex: 1; justify-content: center; padding: 0 10px; }
  .comment-composer { grid-template-columns: auto 1fr; }
  .comment-composer .el-button { grid-column: 2; justify-self: end; }
}
</style>
