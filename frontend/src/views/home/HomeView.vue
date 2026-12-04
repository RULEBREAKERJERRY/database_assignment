<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { ElMessage } from 'element-plus'
import http, { dataOf, requestId } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
import InfiniteScrollSentinel from '../../components/InfiniteScrollSentinel.vue'
import UserAvatar from '../../components/UserAvatar.vue'
import VideoCard from '../../components/VideoCard.vue'
import VideoCover from '../../components/VideoCover.vue'
import { useAuthStore } from '../../stores/auth'
import type { DataRow, PageResult } from '../../types'

const route = useRoute()
const router = useRouter()
const auth = useAuthStore()

const videos = ref<DataRow[]>([])
const showcaseVideos = ref<DataRow[]>([])
const categories = ref<DataRow[]>([])
const authorOptions = ref<DataRow[]>([])
const secondDegreeCreators = ref<DataRow[]>([])
const recPerspective = ref<DataRow | null>(null)
const followBusyId = ref<number | null>(null)
const total = ref(0)
const platformTotal = ref(0)
const loading = ref(false)
const loadingMore = ref(false)
const reachedEnd = ref(false)
const authorLoading = ref(false)

const filters = reactive({
  keyword: '',
  categoryId: undefined as number | undefined,
  authorId: undefined as number | undefined,
  page: 1,
  size: 12
})

const get = (row: DataRow, camel: string, snake: string) => row[camel] ?? row[snake] ?? 0
const hasActiveFilter = computed(() => Boolean(filters.keyword || filters.categoryId || filters.authorId))
const showHero = computed(() => !hasActiveFilter.value && showcaseVideos.value.length > 0)
const hasMore = computed(() => !reachedEnd.value && videos.value.length < total.value)

const rankedShowcase = computed(() =>
  [...showcaseVideos.value].sort(
    (a, b) => Number(get(b, 'playCount', 'play_count')) - Number(get(a, 'playCount', 'play_count'))
  )
)
const featuredVideo = computed(() => rankedShowcase.value[0])
const hotList = computed(() => rankedShowcase.value.slice(0, 5))

let latestVideoRequest = 0
let latestAuthorRequest = 0

async function load() {
  const request = ++latestVideoRequest
  filters.page = 1
  reachedEnd.value = false
  loading.value = true
  loadingMore.value = false
  try {
    const params = {
      keyword: filters.keyword || undefined,
      categoryId: filters.categoryId,
      authorId: filters.authorId,
      page: 1,
      size: filters.size
    }
    const result = dataOf<PageResult<DataRow>>(await http.get('/videos', { params }))
    if (request !== latestVideoRequest) return
    videos.value = result.items
    total.value = result.total
    reachedEnd.value = result.items.length < filters.size || videos.value.length >= result.total
    if (!hasActiveFilter.value) {
      platformTotal.value = result.total
      showcaseVideos.value = result.items
    }
  } finally {
    if (request === latestVideoRequest) loading.value = false
  }
}

async function loadMore() {
  if (loading.value || loadingMore.value || !hasMore.value) return
  const request = ++latestVideoRequest
  const nextPage = filters.page + 1
  loadingMore.value = true
  try {
    const params = {
      keyword: filters.keyword || undefined,
      categoryId: filters.categoryId,
      authorId: filters.authorId,
      page: nextPage,
      size: filters.size
    }
    const result = dataOf<PageResult<DataRow>>(await http.get('/videos', { params }))
    if (request !== latestVideoRequest) return
    const seen = new Set(videos.value.map(item => item.id))
    const fresh = result.items.filter(item => !seen.has(item.id))
    videos.value = [...videos.value, ...fresh]
    filters.page = nextPage
    total.value = result.total
    if (result.items.length < filters.size || fresh.length === 0 || videos.value.length >= result.total) {
      reachedEnd.value = true
    }
  } finally {
    if (request === latestVideoRequest) loadingMore.value = false
  }
}

async function searchAuthors(keyword = '') {
  const request = ++latestAuthorRequest
  authorLoading.value = true
  try {
    const options = dataOf<DataRow[]>(
      await http.get('/users', { params: { keyword: keyword || undefined, limit: 20 } })
    )
    if (request === latestAuthorRequest) authorOptions.value = options
  } finally {
    if (request === latestAuthorRequest) authorLoading.value = false
  }
}

async function loadSecondDegree() {
  if (!auth.isAdmin) return
  try {
    const res = dataOf<DataRow>(await http.get('/statistics/recommendations'))
    recPerspective.value = res.perspectiveUser || null
    secondDegreeCreators.value = (res.secondDegree || []).slice(0, 4)
  } catch {
    secondDegreeCreators.value = []
  }
}

async function quickFollow(uid: number, nickname: string) {
  if (!auth.loggedIn) {
    auth.openAuth('login')
    return
  }
  followBusyId.value = uid
  try {
    await http.post(`/follows/${uid}`, null, { headers: { 'Idempotency-Key': requestId() } })
    ElMessage.success(`已关注 ${nickname}`)
    await loadSecondDegree()
  } finally {
    followBusyId.value = null
  }
}

function syncQuery() {
  const query: Record<string, string> = {}
  if (filters.keyword.trim()) query.keyword = filters.keyword.trim()
  if (filters.authorId) query.authorId = String(filters.authorId)
  router.replace({ query })
}

function search() {
  filters.page = 1
  syncQuery()
  load()
}

function selectCategory(id?: number) {
  filters.categoryId = filters.categoryId === id ? undefined : id
  filters.page = 1
  load()
}

function onAuthorChange() {
  search()
}

function clearAllFilters() {
  filters.keyword = ''
  filters.categoryId = undefined
  filters.authorId = undefined
  filters.page = 1
  router.replace({ query: {} })
  load()
}

watch(
  () => route.query.keyword,
  val => {
    const next = typeof val === 'string' ? val : ''
    if (next !== filters.keyword) {
      filters.keyword = next
      filters.page = 1
      load()
    }
  }
)

watch(
  () => route.query.authorId,
  async val => {
    const next = val ? Number(val) : undefined
    if (next !== filters.authorId) {
      filters.authorId = next
      if (next && !authorOptions.value.some(u => u.id === next)) {
        try {
          const user = dataOf<DataRow>(await http.get(`/users/${next}`))
          authorOptions.value = [{ id: user.id, nickname: user.nickname, username: user.username }, ...authorOptions.value]
        } catch {
          filters.authorId = undefined
        }
      }
      filters.page = 1
      load()
    }
  }
)

watch(() => auth.isAdmin, () => {
  void loadSecondDegree()
}, { immediate: true })

onMounted(async () => {
  categories.value = dataOf<DataRow[]>(await http.get('/categories'))
  await searchAuthors()

  if (typeof route.query.keyword === 'string') {
    filters.keyword = route.query.keyword
  }
  const fromQuery = Number(route.query.authorId)
  if (fromQuery) {
    filters.authorId = fromQuery
    if (!authorOptions.value.some(u => u.id === fromQuery)) {
      try {
        const user = dataOf<DataRow>(await http.get(`/users/${fromQuery}`))
        authorOptions.value = [{ id: user.id, nickname: user.nickname, username: user.username }, ...authorOptions.value]
      } catch {
        filters.authorId = undefined
      }
    }
  }
  await load()
})
</script>

<template>
  <div class="page discovery-page">
    <!-- teriteri-client + art-design-pro Bento Showcase -->
    <section v-if="showHero && featuredVideo" class="hero-bento" aria-label="精选与热播榜">
      <router-link :to="`/videos/${featuredVideo.id}`" class="featured-card">
        <VideoCover :file-path="featuredVideo.filePath ?? featuredVideo.file_path" :cover-path="featuredVideo.coverPath ?? featuredVideo.cover_path" priority />
        <div class="featured-scrim">
          <div class="featured-badges">
            <span class="spotlight-tag"><AppIcon name="sparkles" :size="13" />精选</span>
            <span class="cat-tag">{{ get(featuredVideo, 'categoryName', 'category_name') }}</span>
          </div>

          <div class="featured-body">
            <h2>{{ featuredVideo.title }}</h2>
            <p v-if="featuredVideo.description">{{ featuredVideo.description }}</p>

            <div class="featured-footer">
              <div class="featured-author">
                <UserAvatar :name="String(get(featuredVideo, 'authorName', 'author_name'))" :size="28" />
                <span>{{ get(featuredVideo, 'authorName', 'author_name') }}</span>
              </div>
              <div class="featured-metrics">
                <span><AppIcon name="eye" :size="14" />{{ get(featuredVideo, 'playCount', 'play_count') }} 播放</span>
                <span><AppIcon name="heart" :size="14" />{{ get(featuredVideo, 'currentLikeCount', 'current_like_count') }} 赞</span>
                <span class="watch-btn">立即观看 <AppIcon name="arrow-right" :size="14" /></span>
              </div>
            </div>
          </div>
        </div>
      </router-link>

      <aside class="bento-side">
        <div class="mini-kpi-grid">
          <div class="mini-kpi coral">
            <span class="kpi-icon"><AppIcon name="video" :size="17" /></span>
            <div>
              <b>{{ platformTotal || total }}</b>
              <span>公开作品</span>
            </div>
          </div>
          <div class="mini-kpi blue">
            <span class="kpi-icon"><AppIcon name="compass" :size="17" /></span>
            <div>
              <b>{{ categories.length }}</b>
              <span>频道</span>
            </div>
          </div>
          <div class="mini-kpi emerald">
            <span class="kpi-icon"><AppIcon name="users" :size="17" /></span>
            <div>
              <b>{{ authorOptions.length }}</b>
              <span>活跃作者</span>
            </div>
          </div>
        </div>

        <div class="hot-rank-panel">
          <div class="hot-header">
            <strong><AppIcon name="flame" :size="16" />热门播放榜</strong>
            <router-link v-if="auth.isAdmin" to="/analytics" class="analytics-entry">
              数据洞察 <AppIcon name="arrow-right" :size="12" />
            </router-link>
          </div>
          <div class="hot-list">
            <router-link
              v-for="(item, idx) in hotList"
              :key="item.id"
              :to="`/videos/${item.id}`"
              class="hot-item">
              <span class="rank-num" :class="`rank-${idx + 1}`">{{ idx + 1 }}</span>
              <span class="hot-title">{{ item.title }}</span>
              <small><AppIcon name="eye" :size="12" />{{ get(item, 'playCount', 'play_count') }}</small>
            </router-link>
          </div>
        </div>
      </aside>
    </section>

    <!-- Second-Degree Creator Discovery Strip (WITH RECURSIVE) -->
    <section v-if="auth.isAdmin && showHero && secondDegreeCreators.length" class="rec-strip" aria-label="创作者推荐">
      <div class="rec-strip-head">
        <div class="rec-strip-title">
          <AppIcon name="network" :size="16" />
          <strong>可能认识的创作者</strong>
          <span v-if="recPerspective">
            来自 {{ recPerspective.nickname }} 关注的人所关注的创作者
          </span>
        </div>
        <router-link to="/analytics" class="rec-more">
          查看创作者推荐 <AppIcon name="arrow-right" :size="13" />
        </router-link>
      </div>

      <div class="rec-strip-grid">
        <div v-for="u in secondDegreeCreators" :key="get(u, 'userId', 'user_id')" class="rec-pill-card">
          <router-link :to="`/users/${get(u, 'userId', 'user_id')}`">
            <UserAvatar :name="u.nickname" :size="38" />
          </router-link>
          <div class="rec-pill-info">
            <router-link :to="`/users/${get(u, 'userId', 'user_id')}`">{{ u.nickname }}</router-link>
            <small>经由 {{ get(u, 'bridgeNames', 'bridge_names') }} 关注</small>
          </div>
          <el-button
            v-if="auth.loggedIn && recPerspective && (recPerspective.isCurrentSessionUser ?? recPerspective.is_current_session_user)"
            size="small"
            type="primary"
            plain
            :loading="followBusyId === Number(get(u, 'userId', 'user_id'))"
            @click="quickFollow(Number(get(u, 'userId', 'user_id')), u.nickname)">
            + 关注
          </el-button>
          <router-link v-else :to="`/users/${get(u, 'userId', 'user_id')}`" class="rec-view-btn">
            查看
          </router-link>
        </div>
      </div>
    </section>

    <!-- Channel Strip & Filter Bar -->
    <section class="channel-toolbar" aria-label="筛选栏">
      <div class="category-strip" role="tablist" aria-label="作品分类">
        <button
          type="button"
          :class="{ active: !filters.categoryId }"
          @click="selectCategory()">
          全部频道
        </button>
        <button
          v-for="category in categories"
          :key="category.id"
          type="button"
          :class="{ active: filters.categoryId === category.id }"
          @click="selectCategory(category.id)">
          {{ category.name }}
        </button>
      </div>

      <div class="filter-controls">
        <el-select
          v-model="filters.authorId"
          aria-label="按作者筛选"
          class="author-filter"
          placeholder="筛选创作者"
          clearable
          filterable
          remote
          :remote-method="searchAuthors"
          :loading="authorLoading"
          @change="onAuthorChange">
          <el-option
            v-for="item in authorOptions"
            :key="item.id"
            :label="`${item.nickname} (@${item.username})`"
            :value="item.id" />
        </el-select>

        <button
          type="button"
          class="refresh-btn"
          title="刷新列表"
          @click="load">
          <AppIcon name="refresh" :size="15" />
          <span>换一换</span>
        </button>
      </div>
    </section>

    <div v-if="hasActiveFilter" class="active-filter-bar">
      <span>
        共找到 <b>{{ total }}</b> 个符合条件的作品
        <template v-if="filters.keyword"> · 关键词「{{ filters.keyword }}」</template>
      </span>
      <button type="button" @click="clearAllFilters">清除全部筛选</button>
    </div>

    <!-- Video Feed Grid -->
    <section v-loading="loading" class="results" aria-label="作品列表">
      <div v-if="videos.length" class="video-grid">
        <VideoCard v-for="video in videos" :key="video.id" :video="video" />
      </div>
      <EmptyState
        v-else-if="!loading"
        title="没有找到符合条件的作品"
        description="尝试更换搜索关键词、频道或创作者筛选条件。">
        <el-button v-if="hasActiveFilter" type="primary" plain @click="clearAllFilters">
          重置筛选条件
        </el-button>
      </EmptyState>
    </section>

    <InfiniteScrollSentinel
      :has-more="hasMore"
      :loading="loading || loadingMore"
      :count="videos.length"
      end-text="已经滑到底啦，没有更多作品了"
      @load-more="loadMore" />
  </div>
</template>

<style scoped>
.discovery-page { padding-top: 20px; }

/* Bento Showcase */
.hero-bento {
  display: grid;
  grid-template-columns: minmax(0, 1.35fr) minmax(320px, 1fr);
  gap: 18px;
  margin-bottom: 22px;
}

.featured-card {
  position: relative;
  display: block;
  min-height: 310px;
  overflow: hidden;
  border-radius: var(--radius-panel);
  background: var(--player);
  box-shadow: var(--shadow-panel);
}
.featured-card :deep(.video-cover img),
.featured-card :deep(.video-cover canvas) {
  transition: transform 0.5s cubic-bezier(0.22, 1, 0.36, 1);
}
.featured-card:hover :deep(.video-cover img),
.featured-card:hover :deep(.video-cover canvas) {
  transform: scale(1.04);
}

.featured-scrim {
  position: absolute;
  inset: 0;
  z-index: 2;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  padding: 20px 24px;
  background:
    linear-gradient(180deg, rgb(11 14 20 / 30%) 0%, rgb(11 14 20 / 15%) 38%, rgb(11 14 20 / 88%) 100%);
  color: #fff;
}
.featured-badges {
  display: flex;
  align-items: center;
  gap: 8px;
}
.spotlight-tag {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  padding: 4px 11px;
  border-radius: 999px;
  background: var(--cta-bg);
  color: var(--on-brand-fill);
  font-size: 12px;
  font-weight: 650;
  box-shadow: 0 4px 12px var(--brand-glow);
}
.cat-tag {
  padding: 4px 10px;
  border: 1px solid rgb(255 255 255 / 24%);
  border-radius: 999px;
  background: rgb(255 255 255 / 14%);
  backdrop-filter: blur(6px);
  font-size: 12px;
  font-weight: 600;
}

.featured-body h2 {
  margin: 0;
  font-size: clamp(20px, 2.4vw, 26px);
  font-weight: 750;
  letter-spacing: -0.02em;
  line-height: 1.25;
}
.featured-body p {
  max-width: 560px;
  margin: 7px 0 0;
  color: rgb(255 255 255 / 80%);
  font-size: 13.5px;
  line-height: 1.55;
  display: -webkit-box;
  overflow: hidden;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
}
.featured-footer {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-top: 14px;
}
.featured-author {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 13px;
  font-weight: 600;
}
.featured-metrics {
  display: flex;
  align-items: center;
  gap: 14px;
  font-size: 12.5px;
  font-variant-numeric: tabular-nums;
}
.featured-metrics span {
  display: inline-flex;
  align-items: center;
  gap: 5px;
}
.watch-btn {
  padding: 5px 12px;
  border-radius: 999px;
  background: var(--surface);
  color: var(--text);
  font-weight: 700;
  transition: background-color 0.16s ease, color 0.16s ease;
}
.featured-card:hover .watch-btn {
  background: var(--brand);
  color: #fff;
}

/* Right Bento Column */
.bento-side {
  display: flex;
  min-width: 0;
  flex-direction: column;
  gap: 12px;
}
.mini-kpi-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 10px;
}
.mini-kpi {
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 12px 13px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  box-shadow: var(--shadow-xs);
}
.kpi-icon {
  display: grid;
  width: 36px;
  height: 36px;
  flex: none;
  place-items: center;
  border-radius: 10px;
}
.mini-kpi.coral .kpi-icon { background: var(--brand-soft); color: var(--brand-deep); }
.mini-kpi.blue .kpi-icon { background: var(--accent-blue-soft); color: var(--accent-blue-text); }
.mini-kpi.emerald .kpi-icon { background: var(--success-soft); color: var(--success-text); }
.mini-kpi b {
  display: block;
  color: var(--text);
  font-size: 18px;
  font-weight: 750;
  line-height: 1.1;
  font-variant-numeric: tabular-nums;
}
.mini-kpi div > span {
  display: block;
  margin-top: 3px;
  color: var(--muted);
  font-size: 11.5px;
}

.hot-rank-panel {
  flex: 1;
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  padding: 15px 16px;
  border: 1px solid var(--line);
  border-radius: var(--radius-panel);
  background: var(--surface);
  box-shadow: var(--shadow-panel);
}
.hot-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  margin-bottom: 10px;
}
.hot-header strong {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  color: var(--text);
  font-size: 14px;
  font-weight: 700;
}
.hot-header strong :deep(svg) { color: var(--brand); }
.analytics-entry {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  color: var(--brand-deep);
  font-size: 12px;
  font-weight: 650;
}
.analytics-entry:hover { text-decoration: underline; }

/* Second-Degree Strip */
.rec-strip {
  margin-bottom: 18px;
  padding: 13px 16px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  box-shadow: var(--shadow-xs);
}
.rec-strip-head {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  margin-bottom: 11px;
}
.rec-strip-title {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  gap: 7px;
  font-size: 13.5px;
}
.rec-strip-title :deep(svg) { color: var(--brand); }
.rec-strip-title span { color: var(--muted); font-size: 12px; }
.rec-strip-title code {
  padding: 1px 5px;
  border-radius: 4px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
  font-size: 11px;
}
.rec-more {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  color: var(--brand-deep);
  font-size: 12px;
  font-weight: 650;
}
.rec-strip-grid {
  display: grid;
  grid-template-columns: repeat(auto-fill, minmax(235px, 1fr));
  gap: 10px;
}
.rec-pill-card {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr) auto;
  align-items: center;
  gap: 10px;
  padding: 9px 11px;
  border: 1px solid var(--line);
  border-radius: 11px;
  background: var(--surface-hover);
}
.rec-pill-info { min-width: 0; }
.rec-pill-info a {
  display: block;
  overflow: hidden;
  color: var(--text);
  font-size: 13px;
  font-weight: 650;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.rec-pill-info a:hover { color: var(--brand-deep); }
.rec-pill-info small {
  display: block;
  overflow: hidden;
  margin-top: 2px;
  color: var(--muted);
  font-size: 11.5px;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.rec-view-btn {
  padding: 4px 10px;
  border: 1px solid var(--line);
  border-radius: 7px;
  background: var(--surface);
  color: var(--text-secondary);
  font-size: 12px;
  font-weight: 600;
}
.rec-view-btn:hover { border-color: var(--brand); color: var(--brand-deep); }
.hot-list {
  display: grid;
  gap: 4px;
}
.hot-item {
  display: grid;
  grid-template-columns: 22px minmax(0, 1fr) auto;
  align-items: center;
  gap: 9px;
  padding: 6px 8px;
  border-radius: 9px;
  transition: background-color 0.15s ease;
}
.hot-item:hover { background: var(--surface-subtle); }
.rank-num {
  display: inline-grid;
  width: 20px;
  height: 20px;
  place-items: center;
  border-radius: 6px;
  background: var(--surface-subtle);
  color: var(--muted);
  font-size: 11.5px;
  font-weight: 750;
  font-variant-numeric: tabular-nums;
}
.rank-num.rank-1 { background: var(--rank-gold-bg); color: var(--danger-text); }
.rank-num.rank-2 { background: var(--rank-silver-bg); color: var(--rank-silver-text); }
.rank-num.rank-3 { background: var(--rank-bronze-bg); color: var(--warning-text); }
.hot-title {
  overflow: hidden;
  color: var(--text-secondary);
  font-size: 13px;
  font-weight: 550;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.hot-item:hover .hot-title { color: var(--brand-deep); }
.hot-item small {
  display: inline-flex;
  align-items: center;
  gap: 4px;
  color: var(--muted-light);
  font-size: 11.5px;
  font-variant-numeric: tabular-nums;
}

/* Channel Strip & Filter Controls */
.channel-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 18px;
  padding: 10px 14px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  box-shadow: var(--shadow-xs);
}
.category-strip {
  display: flex;
  flex: 1;
  min-width: 240px;
  gap: 6px;
  overflow-x: auto;
  scrollbar-width: none;
}
.category-strip::-webkit-scrollbar { display: none; }
.category-strip button {
  flex: none;
  padding: 6px 14px;
  border: 1px solid transparent;
  border-radius: 9px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 13px;
  font-weight: 600;
  transition: background-color 0.16s ease, color 0.16s ease, border-color 0.16s ease;
}
.category-strip button:hover {
  background: var(--brand-soft);
  color: var(--brand-deep);
}
.category-strip button.active {
  background: var(--brand);
  color: var(--on-brand-fill);
  box-shadow: 0 4px 10px var(--brand-glow);
}

.filter-controls {
  display: flex;
  align-items: center;
  gap: 8px;
}
.author-filter { width: 210px; }
.refresh-btn {
  display: inline-flex;
  height: 36px;
  align-items: center;
  gap: 6px;
  padding: 0 13px;
  border: 1px solid var(--line);
  border-radius: var(--radius-control);
  background: var(--surface);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 13px;
  font-weight: 600;
  white-space: nowrap;
  transition: border-color 0.16s ease, color 0.16s ease, background-color 0.16s ease;
}
.refresh-btn:hover {
  border-color: var(--brand);
  background: var(--brand-soft);
  color: var(--brand-deep);
}

.active-filter-bar {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 12px;
  margin-bottom: 16px;
  padding: 10px 14px;
  border: 1px solid var(--brand-border);
  border-radius: 11px;
  background: var(--brand-soft);
  color: var(--text-secondary);
  font-size: 13px;
}
.active-filter-bar b { color: var(--brand-deep); }
.active-filter-bar button {
  border: 0;
  background: transparent;
  color: var(--brand-deep);
  cursor: pointer;
  font-size: 12.5px;
  font-weight: 650;
}

.results { min-height: 240px; }

@media (max-width: 1080px) {
  .hero-bento { grid-template-columns: 1fr; }
  .featured-card { min-height: 260px; }
}
@media (max-width: 680px) {
  .filter-controls { width: 100%; }
  .author-filter { flex: 1; width: auto; }
  .mini-kpi-grid { grid-template-columns: 1fr; }
}
</style>
