<script setup lang="ts">
import { computed, onMounted, reactive, ref } from 'vue'
import http, { dataOf } from '../../api/http'
import AppIcon from '../../components/AppIcon.vue'
import AuditTrailDrawer from '../../components/AuditTrailDrawer.vue'
import EmptyState from '../../components/EmptyState.vue'
import PageHeader from '../../components/PageHeader.vue'
import UserAvatar from '../../components/UserAvatar.vue'
import { useAuthStore } from '../../stores/auth'
import type { DataRow, PageResult } from '../../types'

const auth = useAuthStore()

const rows = ref<DataRow[]>([])
const total = ref(0)
const loading = ref(false)
const activeMode = ref<'behaviors' | 'audits'>('behaviors')
const auditRows = ref<DataRow[]>([])
const auditLoading = ref(false)
const auditFilterVideoId = ref<number | undefined>(undefined)
const auditDrawer = ref(false)
const auditDrawerVideoId = ref<number | null>(null)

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

async function loadAudits() {
  if (!auth.isAdmin) return
  auditLoading.value = true
  try {
    auditRows.value = dataOf<DataRow[]>(
      await http.get('/admin/video-audits', { params: { videoId: auditFilterVideoId.value } })
    )
  } finally {
    auditLoading.value = false
  }
}

function switchMode(mode: 'behaviors' | 'audits') {
  activeMode.value = mode
  if (mode === 'audits') loadAudits()
}

function openAuditDrawer(vid: number) {
  auditDrawerVideoId.value = vid
  auditDrawer.value = true
}

onMounted(() => {
  load()
  if (auth.isAdmin) loadAudits()
})
</script>

<template>
  <div class="page behavior-page">
    <PageHeader
      :title="auth.isAdmin ? '全平台行为明细审计' : '个人行为明细追溯'"
      :badge="auth.isAdmin ? 'Admin Global Audit' : 'Behavior Log'"
      :subtitle="auth.isAdmin
        ? '基于事件表与历史记录联合检索：即使取消点赞、取消收藏或逻辑删除作品，完整轨迹依然可追溯。'
        : '按作品、行为类型与时间窗口检索本人的完整操作记录。'">
      <el-button @click="activeMode === 'audits' ? (auditFilterVideoId = undefined, loadAudits()) : reset()">重置条件</el-button>
      <el-button type="primary" @click="activeMode === 'audits' ? loadAudits() : search()">
        <AppIcon name="search" :size="15" />立即检索
      </el-button>
    </PageHeader>

    <div v-if="auth.isAdmin" class="audit-mode-tabs">
      <button type="button" :class="{ active: activeMode === 'behaviors' }" @click="switchMode('behaviors')">
        <AppIcon name="activity" :size="15" />用户行为流水（事件双轨表）
      </button>
      <button type="button" :class="{ active: activeMode === 'audits' }" @click="switchMode('audits')">
        <AppIcon name="shield" :size="15" />触发器状态审计台账（video_audit · {{ auditRows.length }}）
      </button>
    </div>

    <template v-if="activeMode === 'audits' && auth.isAdmin">
      <section class="panel filter-panel">
        <div class="audit-toolbar">
          <div class="audit-explain">
            <strong>MySQL 触发器自动留痕（<code>trg_videos_audit_status</code>）</strong>
            <span>捕获每一次作品状态迁移；无外键旁路表设计保证主表维护不丢失历史审计。</span>
          </div>
          <div class="audit-id-filter">
            <span>按视频 ID 过滤：</span>
            <el-input-number
              v-model="auditFilterVideoId"
              :min="1"
              :controls="false"
              placeholder="全部视频"
              @change="loadAudits" />
          </div>
        </div>
      </section>

      <section class="panel result-panel">
        <el-table v-loading="auditLoading" :data="auditRows">
          <el-table-column label="审计编号" width="100">
            <template #default="scope"><b>#{{ scope.row.id }}</b></template>
          </el-table-column>
          <el-table-column label="关联作品" min-width="230">
            <template #default="scope">
              <div class="video-cell">
                <span class="video-link">{{ scope.row.videoTitle || scope.row.video_title || '（作品记录）' }}</span>
                <small>VID #{{ scope.row.videoId || scope.row.video_id }}</small>
              </div>
            </template>
          </el-table-column>
          <el-table-column label="作品作者" width="140">
            <template #default="scope">{{ scope.row.authorName || scope.row.author_name || '—' }}</template>
          </el-table-column>
          <el-table-column label="状态迁移" width="210">
            <template #default="scope">
              <span class="transition-pill">
                <em>{{ scope.row.oldStatus || scope.row.old_status }}</em>
                →
                <strong>{{ scope.row.newStatus || scope.row.new_status }}</strong>
              </span>
            </template>
          </el-table-column>
          <el-table-column label="触发记录时间" width="190">
            <template #default="scope">
              <span class="mono-time">{{ fmt(scope.row.changedAt || scope.row.changed_at) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="时间线" width="120" align="right">
            <template #default="scope">
              <el-button size="small" @click="openAuditDrawer(Number(scope.row.videoId || scope.row.video_id))">
                查看轨迹
              </el-button>
            </template>
          </el-table-column>
        </el-table>
        <EmptyState
          v-if="!auditLoading && !auditRows.length"
          icon="shield"
          title="暂无触发器状态审计记录"
          description="当任意作品执行逻辑删除时，数据库 AFTER UPDATE 触发器会自动在此生成状态迁移审计。" />
      </section>
    </template>

    <template v-else>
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
    </template>

    <AuditTrailDrawer v-model="auditDrawer" :video-id="auditDrawerVideoId" />
  </div>
</template>

<style scoped>
.audit-mode-tabs {
  display: inline-flex;
  gap: 6px;
  margin-bottom: 16px;
  padding: 4px;
  border: 1px solid var(--line);
  border-radius: 12px;
  background: var(--surface);
}
.audit-mode-tabs button {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 7px 14px;
  border: 0;
  border-radius: 9px;
  background: transparent;
  color: var(--muted);
  cursor: pointer;
  font-size: 13px;
  font-weight: 650;
  transition: all 0.15s ease;
}
.audit-mode-tabs button.active {
  background: var(--brand-soft);
  color: var(--brand-deep);
}
.audit-toolbar {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 14px;
}
.audit-explain strong { display: block; font-size: 14px; color: var(--text); }
.audit-explain span { display: block; margin-top: 4px; font-size: 12.5px; color: var(--muted); }
.audit-explain code {
  padding: 1px 5px;
  border-radius: 4px;
  background: var(--surface-subtle);
  font-size: 11.5px;
}
.audit-id-filter {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  font-size: 12.5px;
  color: var(--muted);
  font-weight: 600;
}
.transition-pill {
  display: inline-flex;
  align-items: center;
  gap: 6px;
  padding: 3px 10px;
  border-radius: 999px;
  background: var(--brand-soft);
  color: var(--muted);
  font-size: 11.5px;
  font-weight: 700;
}
.transition-pill em { font-style: normal; color: #059669; }
.transition-pill strong { color: var(--brand-deep); }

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
