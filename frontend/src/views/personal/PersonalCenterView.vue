<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { ElMessage } from 'element-plus'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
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
let tabRequest = 0
const stats = ref<DataRow>({})
const profile = ref<DataRow>({})
const historyStart = ref('')
const historyEnd = ref('')
const saving = ref(false)

const get = (o: DataRow, c: string, s: string) => o[c] ?? o[s] ?? 0
const isBehaviorTab = computed(() => active.value === 'behaviors')
const profileName = computed(() => profile.value.nickname || auth.user?.nickname || '?')

const labels: Record<string, string> = {
  PLAY: '播放', LIKE: '点赞', UNLIKE: '取消点赞', FAVORITE: '收藏', UNFAVORITE: '取消收藏',
  SHARE: '转发', COMMENT: '评论', COMMENT_DELETE: '删除评论', FOLLOW: '关注', UNFOLLOW: '取消关注',
  history: '观看历史', likes: '当前点赞', favorites: '当前收藏', shares: '转发记录', comments: '评论记录', behaviors: '全部行为'
}

const rowType = (row: DataRow) => row.behaviorType || row.behavior_type || (active.value === 'history' ? 'PLAY' : active.value.toUpperCase())
const rowTitle = (row: DataRow) => row.videoTitle || row.video_title || row.title || row.targetName || row.target_name || '—'
const rowVideoId = (row: DataRow) => row.videoId || row.video_id || row.id
const rowVideoLink = (row: DataRow) => `/videos/${rowVideoId(row)}`
const rowAuthor = (row: DataRow) => row.authorName || row.author_name || row.targetName || row.target_name || '—'
const rowTime = (row: DataRow) => row.occurredAt || row.occurred_at || row.startedAt || row.started_at || row.likedAt || row.liked_at || row.favoritedAt || row.favorited_at || row.sharedAt || row.shared_at || row.createdAt || row.created_at
const rowDetail = (row: DataRow) => row.detail || row.content || ''
const fmt = (time?: string) => time ? String(time).replace('T', ' ').slice(0, 16) : '—'

async function loadTab(requestedPage = 1) {
  const request = ++tabRequest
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

  const data = dataOf<DataRow[] | PageResult<DataRow>>(await http.get(url, { params }))
  if (request !== tabRequest) return
  if (Array.isArray(data)) {
    rows.value = data
    total.value = data.length
    page.value = 1
  } else {
    rows.value = data.items
    total.value = data.total
    page.value = data.page
  }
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
    ElMessage.success('资料已保存')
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
    <PageHeader title="个人中心" subtitle="管理个人资料，并追踪自己的观看、互动与行为记录。" />

    <div class="identity-row">
      <div class="identity-card">
        <UserAvatar :name="profileName" :size="58" />
        <div>
          <h2>{{ profileName }}</h2>
          <p>@{{ profile.username }} · {{ profile.role === 'ADMIN' ? '管理员' : '普通用户' }}</p>
        </div>
      </div>
      <div class="summary-grid">
        <div><b>{{ get(stats, 'activePlayCount', 'active_play_count') }}</b><span>播放</span></div>
        <div><b>{{ get(stats, 'activeLikeCount', 'active_like_count') }}</b><span>点赞</span></div>
        <div><b>{{ get(stats, 'activeFavoriteCount', 'active_favorite_count') }}</b><span>收藏</span></div>
        <div><b>{{ get(stats, 'activeShareCount', 'active_share_count') }}</b><span>转发</span></div>
        <div><b>{{ get(stats, 'activeCommentCount', 'active_comment_count') }}</b><span>评论</span></div>
      </div>
    </div>

    <div class="center-layout">
      <aside class="panel profile-panel">
        <div class="panel-heading">
          <h2>个人资料</h2>
          <span>公开昵称与简介</span>
        </div>
        <el-form label-position="top">
          <el-form-item label="昵称">
            <el-input v-model="profile.nickname" maxlength="50" />
          </el-form-item>
          <el-form-item label="简介">
            <el-input v-model="profile.bio" type="textarea" :rows="6" maxlength="255" show-word-limit />
          </el-form-item>
          <el-button type="primary" :loading="saving" @click="saveProfile">保存资料</el-button>
        </el-form>
      </aside>

      <section class="panel activity-panel">
        <div class="panel-heading">
          <div>
            <h2>行为记录</h2>
            <span>{{ labels[active] }}</span>
          </div>
          <div v-if="active === 'history'" class="history-filters">
            <el-date-picker v-model="historyStart" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="开始时间" />
            <el-date-picker v-model="historyEnd" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="结束时间" />
            <el-button @click="loadTab()">筛选</el-button>
          </div>
        </div>

        <el-tabs v-model="active" @tab-change="loadTab()">
          <el-tab-pane label="观看历史" name="history" />
          <el-tab-pane label="点赞" name="likes" />
          <el-tab-pane label="收藏" name="favorites" />
          <el-tab-pane label="转发" name="shares" />
          <el-tab-pane label="评论" name="comments" />
          <el-tab-pane label="全部行为" name="behaviors" />
        </el-tabs>

        <div v-if="rows.length && !isBehaviorTab" class="activity-list">
          <article v-for="(row, index) in rows" :key="row.id || index" class="activity-row">
            <span class="type-pill">{{ labels[rowType(row)] || rowType(row) }}</span>
            <div class="activity-main">
              <router-link v-if="rowVideoId(row)" :to="rowVideoLink(row)">{{ rowTitle(row) }}</router-link>
              <span v-else>{{ rowTitle(row) }}</span>
              <p v-if="rowDetail(row)">{{ rowDetail(row) }}</p>
              <small>{{ rowAuthor(row) }}</small>
            </div>
            <time>{{ fmt(rowTime(row)) }}</time>
          </article>
        </div>

        <el-table v-else-if="rows.length" :data="rows">
          <el-table-column label="行为" width="130">
            <template #default="scope">
              <span class="type-pill">{{ labels[rowType(scope.row)] || rowType(scope.row) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="对象" min-width="210">
            <template #default="scope">
              <router-link v-if="rowVideoId(scope.row)" :to="rowVideoLink(scope.row)">{{ rowTitle(scope.row) }}</router-link>
              <span v-else>{{ rowTitle(scope.row) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="作者/对象" width="140">
            <template #default="scope">{{ rowAuthor(scope.row) }}</template>
          </el-table-column>
          <el-table-column label="内容" min-width="180" show-overflow-tooltip>
            <template #default="scope">{{ rowDetail(scope.row) || '—' }}</template>
          </el-table-column>
          <el-table-column label="时间" width="165">
            <template #default="scope">{{ fmt(rowTime(scope.row)) }}</template>
          </el-table-column>
        </el-table>

        <EmptyState
          v-else
          icon="activity"
          title="暂无记录"
          description="当前条件下还没有可展示的行为记录。" />

        <el-pagination
          v-if="active !== 'likes' && active !== 'favorites' && total > size"
          background
          layout="total, prev, pager, next"
          :total="total"
          :page-size="size"
          :current-page="page"
          @update:current-page="loadTab" />
      </section>
    </div>
  </div>
</template>

<style scoped>
.center-page { max-width: calc(1180px + (2 * var(--page-gutter))); }
.identity-row {
  display: grid;
  grid-template-columns: 330px minmax(0, 1fr);
  gap: 16px;
  margin-bottom: 20px;
}
.identity-card {
  display: flex;
  align-items: center;
  gap: 14px;
  padding: 20px;
  border: 1px solid var(--line);
  border-radius: var(--radius-panel);
  background: var(--surface);
}
.identity-card h2 { margin: 0; font-size: 20px; font-weight: 650; }
.identity-card p { margin: 5px 0 0; color: var(--muted); font-size: 12px; }
.summary-grid {
  display: grid;
  grid-template-columns: repeat(5, 1fr);
  gap: 10px;
}
.summary-grid div {
  display: grid;
  align-content: center;
  padding: 16px 14px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  text-align: center;
}
.summary-grid b {
  display: block;
  color: var(--text);
  font-size: 22px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
}
.summary-grid span { display: block; margin-top: 5px; color: var(--muted); font-size: 12px; }
.center-layout {
  display: grid;
  grid-template-columns: 330px minmax(0, 1fr);
  gap: 18px;
  align-items: start;
}
.profile-panel,
.activity-panel { padding: 22px; }
.panel-heading {
  display: flex;
  align-items: flex-start;
  justify-content: space-between;
  gap: 14px;
  margin-bottom: 18px;
}
.panel-heading h2 { margin: 0; font-size: 18px; font-weight: 650; }
.panel-heading span { display: block; margin-top: 5px; color: var(--muted); font-size: 12px; }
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
  padding: 15px 0;
  border-top: 1px solid var(--line);
}
.type-pill {
  display: inline-flex;
  width: max-content;
  align-items: center;
  justify-content: center;
  padding: 4px 8px;
  border-radius: 999px;
  background: var(--brand-soft);
  color: var(--brand-deep);
  font-size: 12px;
  font-weight: 600;
  white-space: nowrap;
}
.activity-main { min-width: 0; }
.activity-main a,
.activity-main > span {
  color: var(--text);
  font-size: 14px;
  font-weight: 600;
  overflow-wrap: anywhere;
}
.activity-main a:hover { color: var(--brand); }
.activity-main p {
  margin: 5px 0 0;
  color: var(--text-secondary);
  font-size: 13px;
  line-height: 1.6;
  overflow-wrap: anywhere;
}
.activity-main small { display: block; margin-top: 4px; color: var(--muted); font-size: 12px; }
time { color: var(--muted-light); font-size: 12px; white-space: nowrap; }
.el-pagination { margin-top: 22px; }
@media (max-width: 1050px) {
  .identity-row,
  .center-layout { grid-template-columns: 1fr; }
  .summary-grid { grid-template-columns: repeat(5, 1fr); }
}
@media (max-width: 720px) {
  .summary-grid { grid-template-columns: repeat(2, 1fr); }
  .panel-heading { flex-direction: column; }
  .history-filters { grid-template-columns: 1fr; width: 100%; }
  .activity-row { grid-template-columns: 1fr; gap: 6px; }
}
</style>
