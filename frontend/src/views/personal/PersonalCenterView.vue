<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { ElMessage } from 'element-plus'
import http, { dataOf } from '../../api/http'
import AppIcon, { type IconName } from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
import InfiniteScrollSentinel from '../../components/InfiniteScrollSentinel.vue'
import PageHeader from '../../components/PageHeader.vue'
import UserAvatar from '../../components/UserAvatar.vue'
import { useAuthStore } from '../../stores/auth'
import type { DataRow, PageResult } from '../../types'

const auth = useAuthStore()

const active = ref('history')
const rows = ref<DataRow[]>([])
const total = ref(0)
const page = ref(1)
const size = 20
const tabLoading = ref(false)
const reachedEnd = ref(false)
let tabRequest = 0
const hasMoreRows = computed(() => !reachedEnd.value && rows.value.length < total.value)
const stats = ref<DataRow>({})
const profile = ref<DataRow>({})
const historyStart = ref('')
const historyEnd = ref('')
const saving = ref(false)

const get = (o: DataRow, c: string, s: string) => o[c] ?? o[s] ?? 0
const isBehaviorTab = computed(() => active.value === 'behaviors')
const profileName = computed(() => profile.value.nickname || auth.user?.nickname || '?')

const activeMetrics = computed<{ label: string; count: number; icon: IconName; tone: string; tab: string }[]>(() => [
  { label: '累计观看', count: Number(get(stats.value, 'activePlayCount', 'active_play_count')), icon: 'eye', tone: 'emerald', tab: 'history' },
  { label: '当前点赞', count: Number(get(stats.value, 'activeLikeCount', 'active_like_count')), icon: 'heart', tone: 'coral', tab: 'likes' },
  { label: '当前收藏', count: Number(get(stats.value, 'activeFavoriteCount', 'active_favorite_count')), icon: 'star', tone: 'amber', tab: 'favorites' },
  { label: '累计转发', count: Number(get(stats.value, 'activeShareCount', 'active_share_count')), icon: 'share', tone: 'blue', tab: 'shares' },
  { label: '有效评论', count: Number(get(stats.value, 'activeCommentCount', 'active_comment_count')), icon: 'comment', tone: 'violet', tab: 'comments' }
])

const labels: Record<string, string> = {
  PLAY: '播放', LIKE: '点赞', UNLIKE: '取消点赞', FAVORITE: '收藏', UNFAVORITE: '取消收藏',
  SHARE: '转发', COMMENT: '评论', COMMENT_DELETE: '删除评论', COMMENT_DELETED: '删除评论', FOLLOW: '关注', UNFOLLOW: '取消关注',
  history: '观看历史', likes: '当前点赞作品', favorites: '当前收藏作品', shares: '转发记录', comments: '评论记录', behaviors: '完整行为时间线'
}

const rowType = (row: DataRow) => row.behaviorType || row.behavior_type || (active.value === 'history' ? 'PLAY' : active.value.toUpperCase().replace(/S$/, ''))
const rowTone = (row: DataRow) => {
  const t = rowType(row)
  if (['UNLIKE', 'UNFAVORITE', 'COMMENT_DELETE', 'COMMENT_DELETED', 'UNFOLLOW'].includes(t)) return 'muted'
  if (t === 'PLAY') return 'emerald'
  if (['FAVORITE'].includes(t)) return 'amber'
  if (['SHARE', 'FOLLOW'].includes(t)) return 'blue'
  return 'coral'
}
const rowTitle = (row: DataRow) => row.videoTitle || row.video_title || row.title || row.targetName || row.target_name || '—'
const rowVideoId = (row: DataRow) => row.videoId || row.video_id || row.id
const rowVideoLink = (row: DataRow) => `/videos/${rowVideoId(row)}`
const rowAuthor = (row: DataRow) => row.authorName || row.author_name || row.targetName || row.target_name || '—'
const rowTime = (row: DataRow) => row.occurredAt || row.occurred_at || row.startedAt || row.started_at || row.likedAt || row.liked_at || row.favoritedAt || row.favorited_at || row.sharedAt || row.shared_at || row.createdAt || row.created_at
const rowDetail = (row: DataRow) => row.detail || row.content || ''
const fmt = (time?: string) => time ? String(time).replace('T', ' ').slice(0, 16) : '—'
const rowKey = (row: DataRow, idx?: number) =>
  `${rowType(row)}-${row.id ?? ''}-${rowVideoId(row) ?? ''}-${rowTime(row) ?? idx ?? ''}`

function buildTabQuery(requestedPage: number) {
  let url = '/me/behaviors'
  const params: DataRow = { page: requestedPage, size }
  if (active.value === 'history') {
    url = '/me/history'
    params.includeTotal = true
    params.start = historyStart.value || undefined
    params.end = historyEnd.value || undefined
  } else if (active.value === 'likes') {
    url = '/me/likes'
  } else if (active.value === 'favorites') {
    url = '/me/favorites'
  } else if (active.value === 'shares') {
    params.type = 'SHARE'
  } else if (active.value === 'comments') {
    params.type = 'COMMENT'
  }
  return { url, params }
}

async function loadTab() {
  const request = ++tabRequest
  page.value = 1
  reachedEnd.value = false
  tabLoading.value = true
  try {
    const { url, params } = buildTabQuery(1)
    const data = dataOf<DataRow[] | PageResult<DataRow>>(await http.get(url, { params }))
    if (request !== tabRequest) return
    if (Array.isArray(data)) {
      rows.value = data
      total.value = data.length
      reachedEnd.value = true
    } else {
      rows.value = data.items
      total.value = data.total
      reachedEnd.value = data.items.length < size || rows.value.length >= data.total
    }
  } finally {
    if (request === tabRequest) tabLoading.value = false
  }
}

async function loadMoreRows() {
  if (tabLoading.value || !hasMoreRows.value) return
  const request = ++tabRequest
  const nextPage = page.value + 1
  tabLoading.value = true
  try {
    const { url, params } = buildTabQuery(nextPage)
    const data = dataOf<DataRow[] | PageResult<DataRow>>(await http.get(url, { params }))
    if (request !== tabRequest) return
    if (Array.isArray(data)) {
      rows.value = data
      total.value = data.length
      reachedEnd.value = true
      return
    }
    const seen = new Set(rows.value.map(item => rowKey(item)))
    const fresh = data.items.filter(item => !seen.has(rowKey(item)))
    rows.value = [...rows.value, ...fresh]
    page.value = nextPage
    total.value = data.total
    if (data.items.length < size || fresh.length === 0 || rows.value.length >= data.total) {
      reachedEnd.value = true
    }
  } finally {
    if (request === tabRequest) tabLoading.value = false
  }
}

function switchMetricTab(tab: string) {
  active.value = tab
  loadTab()
}

async function saveProfile() {
  saving.value = true
  try {
    await http.put('/me/profile', {
      nickname: profile.value.nickname,
      bio: profile.value.bio
    })
    if (auth.user) {
      auth.user.nickname = profile.value.nickname
      localStorage.setItem('user', JSON.stringify(auth.user))
    }
    ElMessage.success('个人资料已保存')
  } finally {
    saving.value = false
  }
}

onMounted(async () => {
  profile.value = dataOf(await http.get('/auth/me'))
  stats.value = dataOf(await http.get(`/users/${auth.user!.userId}/statistics`))
  await loadTab()
})
</script>

<template>
  <div class="page center-page">
    <PageHeader title="个人中心" badge="Account & Activity" subtitle="编辑公开资料，查看观看和互动记录。">
      <router-link v-if="auth.user" :to="`/users/${auth.user.userId}`">
        <el-button>查看我的公开主页</el-button>
      </router-link>
    </PageHeader>

    <div class="summary-strip">
      <button
        v-for="item in activeMetrics"
        :key="item.tab"
        type="button"
        class="metric-card"
        :class="[item.tone, { selected: active === item.tab }]"
        @click="switchMetricTab(item.tab)">
        <span class="metric-icon"><AppIcon :name="item.icon" :size="24" /></span>
        <div>
          <b>{{ item.count }}</b>
          <span class="metric-label">{{ item.label }}</span>
        </div>
      </button>
    </div>

    <div class="center-layout">
      <aside class="panel profile-panel">
        <div class="identity-box">
          <UserAvatar :name="profileName" :size="56" />
          <div>
            <h2>{{ profileName }}</h2>
            <p>@{{ profile.username }} · {{ profile.role === 'ADMIN' ? '管理员' : '认证用户' }}</p>
          </div>
        </div>

        <el-form label-position="top">
          <el-form-item label="公开昵称">
            <el-input v-model="profile.nickname" maxlength="50" />
          </el-form-item>
          <el-form-item label="个人简介">
            <el-input v-model="profile.bio" type="textarea" :rows="5" maxlength="255" show-word-limit />
          </el-form-item>
          <el-button type="primary" :loading="saving" style="width:100%" @click="saveProfile">
            保存资料修改
          </el-button>
        </el-form>
      </aside>

      <section class="panel activity-panel">
        <div class="panel-heading">
          <div>
            <h2>主动行为明细</h2>
            <span>{{ labels[active] }} · 共 {{ total }} 条</span>
          </div>
          <div v-if="active === 'history'" class="history-filters">
            <el-date-picker v-model="historyStart" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="开始时间" />
            <el-date-picker v-model="historyEnd" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="结束时间" />
            <el-button type="primary" plain @click="loadTab()">筛选</el-button>
          </div>
        </div>

        <el-tabs v-model="active" @tab-change="loadTab()">
          <el-tab-pane label="观看历史" name="history" />
          <el-tab-pane label="当前点赞" name="likes" />
          <el-tab-pane label="当前收藏" name="favorites" />
          <el-tab-pane label="转发记录" name="shares" />
          <el-tab-pane label="评论记录" name="comments" />
          <el-tab-pane label="全部行为" name="behaviors" />
        </el-tabs>

        <div v-if="rows.length && !isBehaviorTab" class="activity-list">
          <article v-for="(row, index) in rows" :key="rowKey(row, index)" class="activity-row">
            <span class="type-pill" :class="rowTone(row)">{{ labels[rowType(row)] || rowType(row) }}</span>
            <div class="activity-main">
              <router-link v-if="rowVideoId(row)" :to="rowVideoLink(row)">{{ rowTitle(row) }}</router-link>
              <span v-else>{{ rowTitle(row) }}</span>
              <p v-if="rowDetail(row)">{{ rowDetail(row) }}</p>
              <small>创作者：{{ rowAuthor(row) }}</small>
            </div>
            <time>{{ fmt(rowTime(row)) }}</time>
          </article>
        </div>

        <el-table v-else-if="rows.length" :data="rows">
          <el-table-column label="动作" width="125">
            <template #default="scope">
              <span class="type-pill" :class="rowTone(scope.row)">{{ labels[rowType(scope.row)] || rowType(scope.row) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="目标作品 / 用户" min-width="210">
            <template #default="scope">
              <router-link v-if="rowVideoId(scope.row)" :to="rowVideoLink(scope.row)" class="row-link">
                {{ rowTitle(scope.row) }}
              </router-link>
              <span v-else>{{ rowTitle(scope.row) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="所属作者" width="135">
            <template #default="scope">{{ rowAuthor(scope.row) }}</template>
          </el-table-column>
          <el-table-column label="内容摘要" min-width="180" show-overflow-tooltip>
            <template #default="scope">{{ rowDetail(scope.row) || '—' }}</template>
          </el-table-column>
          <el-table-column label="发生时间" width="165">
            <template #default="scope">{{ fmt(rowTime(scope.row)) }}</template>
          </el-table-column>
        </el-table>

        <EmptyState
          v-else-if="!tabLoading"
          icon="activity"
          title="暂无记录"
          description="当前筛选条件下还没有可展示的行为记录。" />

        <InfiniteScrollSentinel
          :has-more="hasMoreRows"
          :loading="tabLoading"
          :count="rows.length"
          end-text="没有更多记录了"
          @load-more="loadMoreRows" />
      </section>
    </div>
  </div>
</template>

<style scoped>
.summary-strip {
  display: grid;
  grid-template-columns: repeat(5, minmax(0, 1fr));
  gap: 12px;
  margin-bottom: 18px;
}
.metric-card {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 15px 16px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  box-shadow: var(--shadow-xs);
  cursor: pointer;
  text-align: left;
  transition: transform 0.16s ease, border-color 0.16s ease, box-shadow 0.16s ease;
}
.metric-card:hover,
.metric-card.selected {
  transform: translateY(-2px);
  border-color: var(--brand);
  box-shadow: var(--shadow-panel);
}
.metric-icon {
  display: grid;
  width: 40px;
  height: 40px;
  flex: none;
  place-items: center;
  border-radius: 11px;
}
.metric-card.emerald .metric-icon { background: var(--success-soft); color: var(--success-text); }
.metric-card.coral .metric-icon { background: var(--brand-soft); color: var(--brand-deep); }
.metric-card.amber .metric-icon { background: var(--warning-soft); color: var(--warning-text); }
.metric-card.blue .metric-icon { background: var(--accent-blue-soft); color: var(--accent-blue-text); }
.metric-card.violet .metric-icon { background: var(--accent-violet-soft); color: var(--accent-violet-text); }
.metric-card b {
  display: block;
  color: var(--text);
  font-size: 21px;
  font-weight: 750;
  line-height: 1.1;
  font-variant-numeric: tabular-nums;
}
.metric-label {
  display: block;
  margin-top: 3px;
  color: var(--muted);
  font-size: 12px;
}

.center-layout {
  display: grid;
  grid-template-columns: 320px minmax(0, 1fr);
  gap: 18px;
  align-items: start;
}

.identity-box {
  display: flex;
  align-items: center;
  gap: 13px;
  margin-bottom: 20px;
  padding-bottom: 18px;
  border-bottom: 1px solid var(--line);
}
.identity-box h2 { margin: 0; font-size: 18px; font-weight: 700; }
.identity-box p { margin: 4px 0 0; color: var(--muted); font-size: 12px; }

.panel-heading {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
  margin-bottom: 14px;
}
.panel-heading h2 { margin: 0; font-size: 17px; font-weight: 700; }
.panel-heading span { display: block; margin-top: 4px; color: var(--muted); font-size: 12px; }
.history-filters {
  display: grid;
  grid-template-columns: 165px 165px auto;
  gap: 8px;
}

.activity-list { display: flex; flex-direction: column; }
.activity-row {
  display: grid;
  grid-template-columns: 88px minmax(0, 1fr) auto;
  gap: 12px;
  align-items: start;
  padding: 14px 4px;
  border-top: 1px solid var(--line);
}
.type-pill {
  display: inline-flex;
  width: max-content;
  align-items: center;
  justify-content: center;
  padding: 3px 9px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 650;
  white-space: nowrap;
}
.type-pill.coral { background: var(--brand-soft); color: var(--brand-deep); }
.type-pill.emerald { background: var(--success-soft); color: var(--success-text); }
.type-pill.amber { background: var(--warning-soft); color: var(--warning-text); }
.type-pill.blue { background: var(--accent-blue-soft); color: var(--accent-blue-text); }
.type-pill.muted { background: var(--surface-subtle); color: var(--muted); }

.activity-main { min-width: 0; }
.activity-main a,
.row-link {
  color: var(--text);
  font-size: 14px;
  font-weight: 650;
}
.activity-main a:hover,
.row-link:hover { color: var(--brand-deep); }
.activity-main p {
  margin: 5px 0 0;
  padding: 7px 10px;
  border-radius: 8px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
  font-size: 13px;
  line-height: 1.55;
}
.activity-main small { display: block; margin-top: 5px; color: var(--muted); font-size: 12px; }
time { color: var(--muted-light); font-size: 12px; white-space: nowrap; font-variant-numeric: tabular-nums; }

@media (max-width: 1060px) {
  .summary-strip { grid-template-columns: repeat(3, 1fr); }
  .center-layout { grid-template-columns: 1fr; }
}
@media (max-width: 680px) {
  .summary-strip { grid-template-columns: repeat(2, 1fr); }
  .history-filters { grid-template-columns: 1fr; width: 100%; }
  .activity-row { grid-template-columns: 1fr; gap: 6px; }
}
</style>
