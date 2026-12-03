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
    title="作品状态记录"
    size="460px"
    @update:model-value="emit('update:modelValue', $event)">
    <div v-loading="loading" class="audit-drawer">
      <template v-if="detail">
        <div class="video-summary-card">
          <div class="summary-top">
            <span class="vid-chip">作品编号 {{ detail.videoId }}</span>
            <span class="state-chip" :class="detail.status === 'PUBLISHED' ? 'pub' : 'del'">
              {{ detail.status === 'PUBLISHED' ? '公开中' : '已删除' }}
            </span>
          </div>
          <h3>{{ detail.title }}</h3>
          <p>首次发布时间：{{ fmt(detail.publishedAt) }}</p>
        </div>

        <div class="timeline-section">
          <h4>状态变更（共 {{ (detail.audits || []).length }} 条记录）</h4>

          <div class="timeline-list">
            <div v-for="item in detail.audits" :key="item.id" class="timeline-node danger">
              <span class="node-dot" />
              <div class="node-card">
                <div class="node-head">
                  <strong>{{ item.action === 'DELETE' ? '删除作品' : '发布作品' }}</strong>
                  <time>{{ fmt(item.changedAt || item.changed_at) }}</time>
                </div>
                <div class="state-flow">
                  <span class="old">{{ (item.oldStatus || item.old_status) === 'DELETED' ? '已删除' : '公开中' }}</span>
                  <AppIcon name="arrow-right" :size="13" />
                  <span class="new">{{ (item.newStatus || item.new_status) === 'DELETED' ? '已删除' : '公开中' }}</span>
                </div>
                <small v-if="item.newDeletedAt || item.new_deleted_at">
                  删除时间：{{ fmt(item.newDeletedAt || item.new_deleted_at) }}
                </small>
              </div>
            </div>

            <!-- Initial Publish Node -->
            <div class="timeline-node initial">
              <span class="node-dot" />
              <div class="node-card">
                <div class="node-head">
                  <strong>首次发布</strong>
                  <time>{{ fmt(detail.publishedAt) }}</time>
                </div>
              </div>
            </div>
          </div>
        </div>
      </template>
      <EmptyState v-else-if="!loading" icon="shield" title="无法读取作品状态记录" />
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
.state-chip.pub { background: var(--success-soft); color: var(--success-text); }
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
  box-shadow: 0 0 0 2px var(--success-border);
}
.timeline-node.danger .node-dot {
  background: var(--brand);
  box-shadow: 0 0 0 2px var(--brand-border);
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
.state-flow .old { color: var(--success-text); }
.state-flow .new { color: var(--brand-deep); }
.node-card small {
  display: block;
  margin-top: 4px;
  color: var(--muted);
  font-size: 12px;
  line-height: 1.5;
}
</style>
