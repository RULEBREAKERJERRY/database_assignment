<script setup lang="ts">
import { ref, watch } from 'vue'
import http, { dataOf } from '../api/http'
import AppIcon from './AppIcon.vue'
import EmptyState from './EmptyState.vue'
import type { DataRow } from '../types'

const props = defineProps<{
  modelValue: boolean
  videoId: number | null
}>()
const emit = defineEmits<{ (e: 'update:modelValue', val: boolean): void }>()

const loading = ref(false)
const detail = ref<DataRow | null>(null)

const fmt = (t?: string) => (t ? String(t).replace('T', ' ').slice(0, 23) : '—')

async function fetchTrail(id: number) {
  loading.value = true
  try {
    detail.value = dataOf<DataRow>(await http.get(`/videos/${id}/audit-trail`))
  } catch {
    detail.value = null
  } finally {
    loading.value = false
  }
}

watch(
  () => [props.modelValue, props.videoId] as const,
  ([open, id]) => {
    if (open && id) fetchTrail(id)
  },
  { immediate: true }
)
</script>

<template>
  <el-drawer
    :model-value="modelValue"
    title="作品状态触发器审计轨迹"
    size="460px"
    @update:model-value="emit('update:modelValue', $event)">
    <div v-loading="loading" class="audit-drawer">
      <template v-if="detail">
        <div class="video-summary-card">
          <div class="summary-top">
            <span class="vid-chip">VID #{{ detail.videoId }}</span>
            <span class="state-chip" :class="detail.status === 'PUBLISHED' ? 'pub' : 'del'">
              {{ detail.status === 'PUBLISHED' ? 'PUBLISHED · 公开中' : 'DELETED · 已逻辑删除' }}
            </span>
          </div>
          <h3>{{ detail.title }}</h3>
          <p>首次发布时间：{{ fmt(detail.publishedAt) }}</p>
        </div>

        <div class="trigger-banner">
          <AppIcon name="shield" :size="17" />
          <div>
            <strong>数据库双触发器保护机制</strong>
            <p>
              <code>AFTER UPDATE (trg_videos_audit_status)</code> 自动捕获状态迁移写入旁路表；
              <code>BEFORE UPDATE (trg_videos_prevent_restore)</code> 强制拦截逻辑删除作品恢复。
            </p>
          </div>
        </div>

        <div class="timeline-section">
          <h4>状态迁移时间线（共 {{ (detail.audits || []).length }} 条触发器审计）</h4>

          <div class="timeline-list">
            <div v-for="item in detail.audits" :key="item.id" class="timeline-node danger">
              <span class="node-dot" />
              <div class="node-card">
                <div class="node-head">
                  <strong>审计 #{{ item.id }} · {{ item.action }}</strong>
                  <time>{{ fmt(item.changedAt || item.changed_at) }}</time>
                </div>
                <div class="state-flow">
                  <span class="old">{{ item.oldStatus || item.old_status }}</span>
                  <AppIcon name="arrow-right" :size="13" />
                  <span class="new">{{ item.newStatus || item.new_status }}</span>
                </div>
                <small v-if="item.newDeletedAt || item.new_deleted_at">
                  记录删除时间戳：{{ fmt(item.newDeletedAt || item.new_deleted_at) }}
                </small>
              </div>
            </div>

            <!-- Initial Publish Node -->
            <div class="timeline-node initial">
              <span class="node-dot" />
              <div class="node-card">
                <div class="node-head">
                  <strong>初始上传发布（INSERT）</strong>
                  <time>{{ fmt(detail.publishedAt) }}</time>
                </div>
                <small>作品首次入库，初始状态为 <code>PUBLISHED</code>（仅标题/简介修改不产生噪声审计）。</small>
              </div>
            </div>
          </div>
        </div>
      </template>
      <EmptyState v-else-if="!loading" icon="shield" title="无法读取审计轨迹" />
    </div>
  </el-drawer>
</template>

<style scoped>
.audit-drawer {
  display: grid;
  gap: 16px;
}

.video-summary-card {
  padding: 15px 16px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface-subtle);
}
.summary-top {
  display: flex;
  align-items: center;
  justify-content: space-between;
  gap: 8px;
  margin-bottom: 8px;
}
.vid-chip {
  padding: 2px 8px;
  border-radius: 6px;
  background: var(--surface);
  color: var(--muted);
  font-size: 11.5px;
  font-weight: 700;
}
.state-chip {
  padding: 3px 9px;
  border-radius: 999px;
  font-size: 11.5px;
  font-weight: 700;
}
.state-chip.pub { background: var(--success-soft); color: #059669; }
.state-chip.del { background: var(--brand-soft); color: var(--brand-deep); }
.video-summary-card h3 {
  margin: 0;
  color: var(--text);
  font-size: 15.5px;
  font-weight: 700;
}
.video-summary-card p {
  margin: 6px 0 0;
  color: var(--muted);
  font-size: 12px;
  font-variant-numeric: tabular-nums;
}

.trigger-banner {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr);
  gap: 10px;
  padding: 12px 14px;
  border: 1px solid #bbf7d0;
  border-radius: var(--radius-card);
  background: #f0fdf4;
  color: #166534;
}
.trigger-banner strong { display: block; font-size: 13px; }
.trigger-banner p { margin: 4px 0 0; font-size: 12px; line-height: 1.55; color: #15803d; }
.trigger-banner code {
  padding: 1px 4px;
  border-radius: 4px;
  background: rgb(255 255 255 / 80%);
  font-size: 11px;
}

.timeline-section h4 {
  margin: 0 0 12px;
  color: var(--text-secondary);
  font-size: 13.5px;
  font-weight: 700;
}

.timeline-list {
  position: relative;
  display: grid;
  gap: 12px;
  padding-left: 18px;
}
.timeline-list::before {
  position: absolute;
  top: 10px;
  bottom: 10px;
  left: 5px;
  width: 2px;
  background: var(--line);
  content: "";
}
.timeline-node { position: relative; }
.node-dot {
  position: absolute;
  top: 14px;
  left: -17px;
  width: 10px;
  height: 10px;
  border: 2px solid #fff;
  border-radius: 50%;
  background: var(--success);
  box-shadow: 0 0 0 2px #bbf7d0;
}
.timeline-node.danger .node-dot {
  background: var(--brand);
  box-shadow: 0 0 0 2px #fecdd3;
}

.node-card {
  padding: 12px 14px;
  border: 1px solid var(--line);
  border-radius: 12px;
  background: var(--surface);
}
.node-head {
  display: flex;
  flex-wrap: wrap;
  align-items: baseline;
  justify-content: space-between;
  gap: 8px;
}
.node-head strong { font-size: 13px; color: var(--text); }
.node-head time { font-size: 11.5px; color: var(--muted-light); font-variant-numeric: tabular-nums; }

.state-flow {
  display: inline-flex;
  align-items: center;
  gap: 7px;
  margin: 8px 0 4px;
  padding: 4px 10px;
  border-radius: 8px;
  background: var(--surface-subtle);
  font-size: 12px;
  font-weight: 700;
}
.state-flow .old { color: #059669; }
.state-flow .new { color: var(--brand-deep); }
.node-card small {
  display: block;
  margin-top: 4px;
  color: var(--muted);
  font-size: 12px;
  line-height: 1.5;
}
</style>
