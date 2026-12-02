<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import http, { dataOf } from '../../api/http'
import EmptyState from '../../components/EmptyState.vue'
import PageHeader from '../../components/PageHeader.vue'
import { useAuthStore } from '../../stores/auth'
import type { DataRow, PageResult } from '../../types'

const auth = useAuthStore()

const rows = ref<DataRow[]>([])
const total = ref(0)
const loading = ref(false)

const filters = reactive({
  userId: undefined as number | undefined,
  videoId: undefined as number | undefined,
  type: '',
  start: '',
  end: '',
  page: 1,
  size: 20
})

const typeOptions = [
  { value: 'PLAY', label: '播放' },
  { value: 'LIKE', label: '点赞' },
  { value: 'UNLIKE', label: '取消点赞' },
  { value: 'FAVORITE', label: '收藏' },
  { value: 'UNFAVORITE', label: '取消收藏' },
  { value: 'SHARE', label: '转发' },
  { value: 'COMMENT', label: '评论' },
  { value: 'COMMENT_DELETE', label: '删除评论' },
  { value: 'FOLLOW', label: '关注' },
  { value: 'UNFOLLOW', label: '取消关注' }
]
const labelMap = Object.fromEntries(typeOptions.map(option => [option.value, option.label]))
const activeFilters = computed(() => [filters.userId, filters.videoId, filters.type, filters.start, filters.end].filter(Boolean).length)

function typeOf(row: DataRow) {
  return row.behaviorType || row.behavior_type || ''
}
function labelOf(row: DataRow) {
  return labelMap[typeOf(row)] || typeOf(row) || '—'
}
function toneOf(row: DataRow) {
  const type = typeOf(row)
  if (['LIKE', 'FAVORITE', 'SHARE', 'COMMENT', 'FOLLOW'].includes(type)) return 'positive'
  if (['UNLIKE', 'UNFAVORITE', 'COMMENT_DELETE', 'UNFOLLOW'].includes(type)) return 'negative'
  return 'neutral'
}
function fmt(time?: string) {
  return time ? String(time).replace('T', ' ').slice(0, 19) : '—'
}

async function load() {
  loading.value = true
  try {
    const url = auth.isAdmin ? '/admin/behaviors' : '/me/behaviors'
    const params = {
      ...filters,
      start: filters.start || undefined,
      end: filters.end || undefined
    }
    const result = dataOf<PageResult<DataRow>>(await http.get(url, { params }))
    rows.value = result.items
    total.value = result.total
  } finally {
    loading.value = false
  }
}

function search() {
  filters.page = 1
  load()
}

function reset() {
  filters.userId = undefined
  filters.videoId = undefined
  filters.type = ''
  filters.start = ''
  filters.end = ''
  search()
}

function onSizeChange() {
  filters.page = 1
  load()
}

onMounted(load)
</script>

<template>
  <div class="page behavior-page">
    <PageHeader
      title="行为明细查询"
      :subtitle="auth.isAdmin ? '管理员可组合条件查询全平台行为。' : '你只能查询自己的完整行为历史。'">
      <el-button @click="reset">重置筛选</el-button>
      <el-button type="primary" @click="search">查询</el-button>
    </PageHeader>

    <section class="filter-panel">
      <div class="filter-grid">
        <label v-if="auth.isAdmin">
          <span>用户 ID</span>
          <el-input-number v-model="filters.userId" :min="1" :controls="false" placeholder="全部用户" />
        </label>
        <label>
          <span>视频 ID</span>
          <el-input-number v-model="filters.videoId" :min="1" :controls="false" placeholder="全部视频" />
        </label>
        <label>
          <span>行为类型</span>
          <el-select v-model="filters.type" clearable placeholder="全部类型">
            <el-option v-for="option in typeOptions" :key="option.value" :label="option.label" :value="option.value" />
          </el-select>
        </label>
        <label>
          <span>开始时间</span>
          <el-date-picker v-model="filters.start" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="不限制" />
        </label>
        <label>
          <span>结束时间</span>
          <el-date-picker v-model="filters.end" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="不限制" />
        </label>
      </div>
      <div class="filter-summary">
        已启用 {{ activeFilters }} 项筛选 · 共 {{ total }} 条结果
      </div>
    </section>

    <section class="panel result-panel">
      <el-table v-loading="loading" :data="rows">
        <el-table-column label="行为" width="125">
          <template #default="scope">
            <span class="behavior-tag" :class="toneOf(scope.row)">{{ labelOf(scope.row) }}</span>
          </template>
        </el-table-column>
        <el-table-column v-if="auth.isAdmin" label="用户" width="160">
          <template #default="scope">
            <div class="actor-cell">
              <b>{{ scope.row.actorName || scope.row.actor_name }}</b>
              <span>ID {{ scope.row.actorUserId || scope.row.actor_user_id }}</span>
            </div>
          </template>
        </el-table-column>
        <el-table-column label="视频" min-width="220">
          <template #default="scope">
            <router-link
              v-if="scope.row.videoId || scope.row.video_id"
              class="video-link"
              :to="`/videos/${scope.row.videoId || scope.row.video_id}`">
              {{ scope.row.videoTitle || scope.row.video_title }}
            </router-link>
            <span v-else class="muted">—</span>
          </template>
        </el-table-column>
        <el-table-column label="对象/作者" width="145">
          <template #default="scope">{{ scope.row.targetName || scope.row.target_name || '—' }}</template>
        </el-table-column>
        <el-table-column label="内容" min-width="170" show-overflow-tooltip>
          <template #default="scope">{{ scope.row.detail || '—' }}</template>
        </el-table-column>
        <el-table-column label="发生时间" width="175">
          <template #default="scope">{{ fmt(scope.row.occurredAt || scope.row.occurred_at) }}</template>
        </el-table-column>
      </el-table>

      <EmptyState
        v-if="!loading && !rows.length"
        icon="activity"
        title="暂无符合条件的行为"
        description="调整筛选条件后重新查询。" />

      <el-pagination
        v-if="total > 0"
        background
        layout="total, sizes, prev, pager, next, jumper"
        :page-sizes="[10, 20, 50, 100]"
        :total="total"
        v-model:current-page="filters.page"
        v-model:page-size="filters.size"
        @current-change="load"
        @size-change="onSizeChange" />
    </section>
  </div>
</template>

<style scoped>
.filter-panel {
  margin-bottom: 18px;
  padding: 18px;
  border: 1px solid var(--line);
  border-radius: var(--radius-panel);
  background: var(--surface);
}
.filter-grid {
  display: grid;
  grid-template-columns: repeat(5, minmax(150px, 1fr));
  gap: 12px;
}
label { display: grid; gap: 7px; min-width: 0; }
label > span {
  color: var(--muted);
  font-size: 12px;
  font-weight: 500;
}
label :deep(.el-input-number),
label :deep(.el-select),
label :deep(.el-date-editor) { width: 100%; }
.filter-summary {
  margin-top: 13px;
  color: var(--muted);
  font-size: 12px;
}
.result-panel { padding: 8px 14px 16px; }
.behavior-tag {
  display: inline-flex;
  min-width: 68px;
  justify-content: center;
  padding: 4px 9px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 600;
  white-space: nowrap;
}
.behavior-tag.positive { background: var(--brand-soft); color: var(--brand-deep); }
.behavior-tag.negative { background: var(--surface-subtle); color: var(--muted); }
.behavior-tag.neutral { background: var(--success-soft); color: var(--success); }
.actor-cell { display: grid; gap: 2px; }
.actor-cell b { color: var(--text); font-size: 13px; }
.actor-cell span { color: var(--muted-light); font-size: 11px; }
.video-link { color: var(--text); font-weight: 500; }
.video-link:hover { color: var(--brand); }
.el-pagination { margin-top: 20px; }
@media (max-width: 1100px) {
  .filter-grid { grid-template-columns: repeat(3, 1fr); }
}
@media (max-width: 720px) {
  .filter-grid { grid-template-columns: 1fr; }
}
</style>
