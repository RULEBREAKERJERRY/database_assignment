<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import EmptyState from '../../components/EmptyState.vue'
import PageHeader from '../../components/PageHeader.vue'
import UserAvatar from '../../components/UserAvatar.vue'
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
  { value: '', label: '全部类型' },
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
const labelMap = Object.fromEntries(typeOptions.filter(o => o.value).map(option => [option.value, option.label]))
const activeFilters = computed(() => [filters.userId, filters.videoId, filters.type, filters.start, filters.end].filter(Boolean).length)

function typeOf(row: DataRow) {
  return row.behaviorType || row.behavior_type || ''
}
function labelOf(row: DataRow) {
  return labelMap[typeOf(row)] || typeOf(row) || '—'
}
function toneOf(row: DataRow) {
  const type = typeOf(row)
  if (type === 'PLAY') return 'emerald'
  if (['LIKE'].includes(type)) return 'coral'
  if (['FAVORITE'].includes(type)) return 'amber'
  if (['SHARE', 'FOLLOW', 'COMMENT'].includes(type)) return 'blue'
  return 'muted'
}
function fmt(time?: string) {
  return time ? String(time).replace('T', ' ').slice(0, 19) : '—'
}

async function load() {
  loading.value = true
  try {
    const url = auth.isAdmin ? '/admin/behaviors' : '/me/behaviors'
    const params = {
      userId: filters.userId,
      videoId: filters.videoId,
      type: filters.type || undefined,
      start: filters.start || undefined,
      end: filters.end || undefined,
      page: filters.page,
      size: filters.size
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

function quickSelectType(val: string) {
  filters.type = val
  search()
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
      :title="auth.isAdmin ? '全平台行为明细审计' : '个人行为明细追溯'"
      :badge="auth.isAdmin ? 'Admin Global Audit' : 'Behavior Log'"
      :subtitle="auth.isAdmin
        ? '基于事件表与历史记录联合检索：即使取消点赞、取消收藏或逻辑删除作品，完整轨迹依然可追溯。'
        : '按作品、行为类型与时间窗口检索本人的完整操作记录。'">
      <el-button @click="reset">重置条件</el-button>
      <el-button type="primary" @click="search"><AppIcon name="search" :size="15" />立即检索</el-button>
    </PageHeader>

    <section class="panel filter-panel">
      <div class="quick-type-strip">
        <button
          v-for="item in typeOptions"
          :key="item.value || 'all'"
          type="button"
          :class="{ active: filters.type === item.value }"
          @click="quickSelectType(item.value)">
          {{ item.label }}
        </button>
      </div>

      <div class="filter-grid" :class="{ 'user-mode': !auth.isAdmin }">
        <label v-if="auth.isAdmin">
          <span>操作用户 ID</span>
          <el-input-number v-model="filters.userId" :min="1" :controls="false" placeholder="全部用户" @change="search" />
        </label>
        <label>
          <span>目标视频 ID</span>
          <el-input-number v-model="filters.videoId" :min="1" :controls="false" placeholder="全部视频" @change="search" />
        </label>
        <label>
          <span>起始时间</span>
          <el-date-picker v-model="filters.start" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="不限起始时间" />
        </label>
        <label>
          <span>截止时间</span>
          <el-date-picker v-model="filters.end" value-format="YYYY-MM-DDTHH:mm:ss" type="datetime" placeholder="不限截止时间" />
        </label>
      </div>

      <div class="filter-footer">
        <span>
          <AppIcon name="filter" :size="13" />
          已启用 <b>{{ activeFilters }}</b> 项筛选条件
        </span>
        <span>匹配总记录数：<b>{{ total }}</b> 条</span>
      </div>
    </section>

    <section class="panel result-panel">
      <el-table v-loading="loading" :data="rows">
        <el-table-column label="行为类型" width="120">
          <template #default="scope">
            <span class="behavior-tag" :class="toneOf(scope.row)">{{ labelOf(scope.row) }}</span>
          </template>
        </el-table-column>

        <el-table-column v-if="auth.isAdmin" label="操作用户" width="175">
          <template #default="scope">
            <router-link
              :to="`/users/${scope.row.actorUserId || scope.row.actor_user_id}`"
              class="actor-cell">
              <UserAvatar :name="scope.row.actorName || scope.row.actor_name" :size="28" />
              <div>
                <b>{{ scope.row.actorName || scope.row.actor_name }}</b>
                <span>UID #{{ scope.row.actorUserId || scope.row.actor_user_id }}</span>
              </div>
            </router-link>
          </template>
        </el-table-column>

        <el-table-column label="关联视频" min-width="230">
          <template #default="scope">
            <div v-if="scope.row.videoId || scope.row.video_id" class="video-cell">
              <router-link
                class="video-link"
                :to="`/videos/${scope.row.videoId || scope.row.video_id}`">
                {{ scope.row.videoTitle || scope.row.video_title }}
              </router-link>
              <small>VID #{{ scope.row.videoId || scope.row.video_id }}</small>
            </div>
            <span v-else class="muted">—</span>
          </template>
        </el-table-column>

        <el-table-column label="目标作者 / 用户" width="145">
          <template #default="scope">{{ scope.row.targetName || scope.row.target_name || '—' }}</template>
        </el-table-column>

        <el-table-column label="评论文本 / 明细" min-width="180" show-overflow-tooltip>
          <template #default="scope">{{ scope.row.detail || '—' }}</template>
        </el-table-column>

        <el-table-column label="精确发生时间" width="180">
          <template #default="scope">
            <span class="mono-time">{{ fmt(scope.row.occurredAt || scope.row.occurred_at) }}</span>
          </template>
        </el-table-column>
      </el-table>

      <EmptyState
        v-if="!loading && !rows.length"
        icon="activity"
        title="暂无符合条件的行为记录"
        description="可以放宽时间范围或清除视频/用户编号筛选。" />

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
  padding: 18px 20px;
}

.quick-type-strip {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  margin-bottom: 16px;
  padding-bottom: 14px;
  border-bottom: 1px solid var(--line);
}
.quick-type-strip button {
  padding: 5px 12px;
  border: 1px solid transparent;
  border-radius: 999px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 12.5px;
  font-weight: 600;
  transition: background-color 0.15s ease, color 0.15s ease;
}
.quick-type-strip button:hover {
  background: var(--brand-soft);
  color: var(--brand-deep);
}
.quick-type-strip button.active {
  background: var(--brand);
  color: #fff;
}

.filter-grid {
  display: grid;
  grid-template-columns: repeat(4, minmax(150px, 1fr));
  gap: 12px;
}
.filter-grid.user-mode {
  grid-template-columns: repeat(3, minmax(150px, 1fr));
}
label { display: grid; gap: 6px; min-width: 0; }
label > span {
  color: var(--muted);
  font-size: 12px;
  font-weight: 600;
}
label :deep(.el-input-number),
label :deep(.el-date-editor) { width: 100%; }

.filter-footer {
  display: flex;
  flex-wrap: wrap;
  justify-content: space-between;
  gap: 8px;
  margin-top: 14px;
  padding-top: 12px;
  border-top: 1px dashed var(--line);
  color: var(--muted);
  font-size: 12.5px;
}
.filter-footer span {
  display: inline-flex;
  align-items: center;
  gap: 5px;
}
.filter-footer b { color: var(--brand-deep); font-variant-numeric: tabular-nums; }

.result-panel { padding: 8px 16px 18px; }

.behavior-tag {
  display: inline-flex;
  min-width: 68px;
  justify-content: center;
  padding: 3px 9px;
  border-radius: 999px;
  font-size: 12px;
  font-weight: 650;
  white-space: nowrap;
}
.behavior-tag.emerald { background: var(--success-soft); color: #059669; }
.behavior-tag.coral { background: var(--brand-soft); color: var(--brand-deep); }
.behavior-tag.amber { background: var(--warning-soft); color: #d97706; }
.behavior-tag.blue { background: var(--accent-blue-soft); color: #0284c7; }
.behavior-tag.muted { background: var(--surface-subtle); color: var(--muted); }

.actor-cell {
  display: inline-flex;
  align-items: center;
  gap: 9px;
}
.actor-cell div { display: grid; line-height: 1.25; }
.actor-cell b { color: var(--text); font-size: 13px; font-weight: 650; }
.actor-cell:hover b { color: var(--brand-deep); }
.actor-cell span { color: var(--muted-light); font-size: 11px; }

.video-cell { display: grid; gap: 2px; }
.video-link { color: var(--text); font-weight: 600; }
.video-link:hover { color: var(--brand-deep); }
.video-cell small { color: var(--muted-light); font-size: 11px; }
.mono-time { font-variant-numeric: tabular-nums; color: var(--muted); font-size: 12.5px; }

.el-pagination { margin-top: 20px; }

@media (max-width: 980px) {
  .filter-grid,
  .filter-grid.user-mode { grid-template-columns: repeat(2, 1fr); }
}
@media (max-width: 600px) {
  .filter-grid,
  .filter-grid.user-mode { grid-template-columns: 1fr; }
}
</style>
