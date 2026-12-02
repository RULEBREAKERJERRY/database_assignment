<script setup lang="ts">
import { computed } from 'vue'
import VideoCover from './VideoCover.vue'
import UserAvatar from './UserAvatar.vue'
import AppIcon from './AppIcon.vue'
import type { DataRow } from '../types'

const props = withDefaults(defineProps<{ video: DataRow; showAuthor?: boolean }>(), { showAuthor: true })

const get = (camel: string, snake: string) => props.video[camel] ?? props.video[snake] ?? 0
const title = computed(() => props.video.title || '未命名作品')
const author = computed(() => get('authorName', 'author_name') || '未知作者')
const category = computed(() => get('categoryName', 'category_name') || '未分类')
const publishedAt = computed(() => {
  const value = props.video.publishedAt || props.video.published_at
  return value ? String(value).replace('T', ' ').slice(0, 10) : ''
})
const plays = computed(() => get('playCount', 'play_count'))
const likes = computed(() => get('currentLikeCount', 'current_like_count'))
const comments = computed(() => get('validCommentCount', 'valid_comment_count'))
const filePath = computed(() => props.video.filePath ?? props.video.file_path)
</script>

<template>
  <router-link :to="`/videos/${video.id}`" class="video-card" :aria-label="`观看：${title}`">
    <div class="card-media">
      <VideoCover :file-path="filePath" />
      <span class="play-badge" aria-hidden="true"><AppIcon name="play" :size="15" /></span>
      <span class="category-badge">{{ category }}</span>
    </div>
    <div class="card-body">
      <h3>{{ title }}</h3>
      <div v-if="showAuthor" class="author-row">
        <UserAvatar :name="author" :size="24" />
        <span class="author-name">{{ author }}</span>
        <time v-if="publishedAt">{{ publishedAt }}</time>
      </div>
      <div class="metric-row">
        <span><AppIcon name="eye" :size="15" />{{ plays }}</span>
        <span><AppIcon name="heart" :size="15" />{{ likes }}</span>
        <span><AppIcon name="comment" :size="15" />{{ comments }}</span>
      </div>
    </div>
  </router-link>
</template>

<style scoped>
.video-card {
  display: block;
  min-width: 0;
  overflow: hidden;
  border: 1px solid transparent;
  border-radius: var(--radius-card);
  background: var(--surface);
  color: var(--text);
  transition: border-color .18s ease, transform .18s ease, box-shadow .18s ease;
}
.video-card:hover {
  transform: translateY(-3px);
  border-color: var(--line-strong);
  box-shadow: var(--shadow-card);
}
.card-media {
  position: relative;
  aspect-ratio: 16 / 10;
  overflow: hidden;
  background: var(--player);
}
.play-badge {
  position: absolute;
  top: 12px;
  left: 12px;
  display: grid;
  width: 34px;
  height: 34px;
  place-items: center;
  border-radius: 50%;
  background: rgb(255 255 255 / 94%);
  color: var(--brand);
  opacity: 0;
  transition: opacity .18s ease;
}
.video-card:hover .play-badge { opacity: 1; }
.category-badge {
  position: absolute;
  right: 10px;
  bottom: 10px;
  max-width: 45%;
  overflow: hidden;
  padding: 3px 8px;
  border-radius: 999px;
  background: rgb(17 17 20 / 72%);
  color: #fff;
  font-size: 11px;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.card-body { padding: 14px 15px 15px; }
h3 {
  display: -webkit-box;
  min-height: 2.65em;
  overflow: hidden;
  margin: 0;
  color: var(--text);
  font-size: 15px;
  font-weight: 600;
  line-height: 1.35;
  -webkit-box-orient: vertical;
  -webkit-line-clamp: 2;
}
.author-row {
  display: flex;
  align-items: center;
  gap: 7px;
  min-width: 0;
  margin-top: 11px;
  color: var(--muted);
  font-size: 12px;
}
.author-name { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
time { margin-left: auto; flex: none; color: var(--muted-light); }
.metric-row {
  display: flex;
  align-items: center;
  gap: 14px;
  margin-top: 12px;
  color: var(--muted);
  font-size: 12px;
  font-variant-numeric: tabular-nums;
}
.metric-row span { display: inline-flex; align-items: center; gap: 5px; }
</style>
