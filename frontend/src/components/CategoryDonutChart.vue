<script setup lang="ts">
import { computed, ref } from 'vue'
import { useThemeStore } from '../stores/theme'
import type { DataRow } from '../types'

const props = defineProps<{ items: DataRow[] }>()
const emit = defineEmits<{ (e: 'select', categoryId: number): void }>()

const theme = useThemeStore()
const colors = computed(() => theme.palette.chartSeries)

const hoveredIdx = ref<number | null>(null)

const R = 64
const C = 2 * Math.PI * R

const normalized = computed(() => {
  const rows = props.items || []
  const total = rows.reduce((sum, r) => sum + Number(r.playCount ?? r.play_count ?? 0), 0)
  let acc = 0
  return rows.map((r, idx) => {
    const plays = Number(r.playCount ?? r.play_count ?? 0)
    const videos = Number(r.videoCount ?? r.video_count ?? 0)
    const pct = total > 0 ? (plays / total) * 100 : 0
    const len = total > 0 ? (plays / total) * C : 0
    const offset = -acc
    acc += len
    return {
      idx,
      id: Number(r.categoryId ?? r.category_id ?? 0),
      name: String(r.categoryName ?? r.category_name ?? '未分类'),
      plays,
      videos,
      pct: Number(r.sharePct ?? r.share_pct ?? pct.toFixed(1)),
      color: colors.value[idx % colors.value.length],
      dashArray: `${Math.max(0, len - (plays > 0 ? 2 : 0))} ${C}`,
      dashOffset: offset
    }
  })
})

const grandTotal = computed(() =>
  normalized.value.reduce((sum, item) => sum + item.plays, 0)
)
const activeItem = computed(() =>
  hoveredIdx.value !== null ? normalized.value[hoveredIdx.value] : undefined
)
</script>

<template>
  <div class="donut-layout" @mouseleave="hoveredIdx = null">
    <div class="donut-ring-box">
      <svg viewBox="0 0 168 168" role="img" aria-label="各分类播放占比环形图">
        <circle cx="84" cy="84" :r="R" fill="none" stroke="var(--surface-subtle)" stroke-width="20" />
        <g transform="rotate(-90 84 84)">
          <circle
            v-for="seg in normalized"
            :key="seg.id"
            cx="84"
            cy="84"
            :r="R"
            fill="none"
            :stroke="seg.color"
            :stroke-width="hoveredIdx === seg.idx ? 24 : 19"
            :stroke-dasharray="seg.dashArray"
            :stroke-dashoffset="seg.dashOffset"
            class="donut-seg"
            @mouseenter="hoveredIdx = seg.idx"
            @click="emit('select', seg.id)" />
        </g>
      </svg>

      <div class="donut-center">
        <template v-if="activeItem">
          <b>{{ activeItem.pct }}%</b>
          <span>{{ activeItem.name }} · {{ activeItem.plays }}播</span>
        </template>
        <template v-else>
          <b>{{ grandTotal }}</b>
          <span>累计总播放</span>
        </template>
      </div>
    </div>

    <div class="donut-legend">
      <button
        v-for="seg in normalized"
        :key="seg.id"
        type="button"
        class="legend-row"
        :class="{ active: hoveredIdx === seg.idx }"
        @mouseenter="hoveredIdx = seg.idx"
        @click="emit('select', seg.id)">
        <span class="swatch" :style="{ background: seg.color }" />
        <span class="cat-name">{{ seg.name }}</span>
        <b>{{ seg.pct }}%</b>
      </button>
    </div>
  </div>
</template>

<style scoped>
.donut-layout {
  display: grid;
  grid-template-columns: 152px minmax(0, 1fr);
  gap: 14px;
  align-items: center;
}

.donut-ring-box {
  position: relative;
  width: 152px;
  height: 152px;
  margin: 0 auto;
}
svg {
  display: block;
  width: 100%;
  height: 100%;
}
.donut-seg {
  cursor: pointer;
  transition: stroke-width 0.18s ease, opacity 0.18s ease;
}

.donut-center {
  position: absolute;
  inset: 0;
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  pointer-events: none;
  text-align: center;
}
.donut-center b {
  color: var(--text);
  font-size: 21px;
  font-weight: 750;
  line-height: 1.1;
  font-variant-numeric: tabular-nums;
}
.donut-center span {
  margin-top: 4px;
  color: var(--muted);
  font-size: 11.5px;
}

.donut-legend {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 6px;
}
.legend-row {
  display: grid;
  grid-template-columns: 8px minmax(0, 1fr) auto;
  align-items: center;
  gap: 6px;
  padding: 6px 9px;
  border: 1px solid transparent;
  border-radius: 8px;
  background: var(--surface-subtle);
  color: var(--text-secondary);
  cursor: pointer;
  font-size: 12px;
  text-align: left;
  transition: background-color 0.15s ease, border-color 0.15s ease;
}
.legend-row:hover,
.legend-row.active {
  border-color: var(--brand);
  background: var(--brand-soft);
}
.swatch {
  width: 8px;
  height: 8px;
  border-radius: 50%;
}
.cat-name {
  overflow: hidden;
  font-weight: 600;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.legend-row small {
  color: var(--muted-light);
  font-size: 11px;
}
.legend-row b {
  color: var(--text);
  font-size: 12px;
  font-variant-numeric: tabular-nums;
}

@media (max-width: 560px) {
  .donut-layout { grid-template-columns: 1fr; }
}
</style>
