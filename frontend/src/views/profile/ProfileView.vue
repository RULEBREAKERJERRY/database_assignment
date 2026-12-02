<script setup lang="ts">
import { computed, onMounted, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { ElMessage } from 'element-plus'
import http, { dataOf, requestId } from '../../api/http'
import EmptyState from '../../components/EmptyState.vue'
import UserAvatar from '../../components/UserAvatar.vue'
import VideoCard from '../../components/VideoCard.vue'
import { useAuthStore } from '../../stores/auth'
import type { DataRow, PageResult } from '../../types'

const route = useRoute()
const auth = useAuthStore()

const profile = ref<DataRow>({})
const stats = ref<DataRow>({})
const videos = ref<DataRow[]>([])
const followingList = ref<DataRow[]>([])
const followerList = ref<DataRow[]>([])
const activeTab = ref('works')
const isFollowing = ref(false)
const followBusy = ref(false)

const userId = computed(() => Number(route.params.id))
const isSelf = computed(() => auth.user?.userId === userId.value)
const value = (row: DataRow, camel: string, snake: string) => row[camel] ?? row[snake] ?? 0
const fmt = (t?: string) => (t ? String(t).replace('T', ' ').slice(0, 19) : '')
const profileName = computed(() => String(profile.value.nickname || '?'))
const profileBio = computed(() => profile.value.bio || '这个人还没有填写简介。')

/** 关系列表只在切到对应页签时拉取，避免每次进主页都多两次查询。 */
const loaded = { following: false, followers: false }

async function loadRelations(which: 'following' | 'followers') {
  if (loaded[which]) return
  loaded[which] = true
  const rows = dataOf<DataRow[]>(await http.get(`/users/${userId.value}/${which}`))
  if (which === 'following') followingList.value = rows
  else followerList.value = rows
}

function onTabChange(name: string | number) {
  if (name === 'following' || name === 'followers') loadRelations(name)
}

async function load() {
  loaded.following = false
  loaded.followers = false
  followingList.value = []
  followerList.value = []
  activeTab.value = 'works'

  profile.value = dataOf(await http.get(`/users/${userId.value}`))
  stats.value = dataOf(await http.get(`/users/${userId.value}/statistics`))
  videos.value = dataOf<PageResult<DataRow>>(
    await http.get('/videos', { params: { authorId: userId.value, size: 50 } })
  ).items

  isFollowing.value = false
  if (auth.loggedIn && !isSelf.value) {
    const state = dataOf<{ following: boolean }>(await http.get(`/follows/${userId.value}/state`))
    isFollowing.value = state.following
  }
}

async function toggleFollow() {
  if (!auth.loggedIn) {
    ElMessage.warning('请先登录')
    return
  }
  followBusy.value = true
  try {
    const config = { headers: { 'Idempotency-Key': requestId() } }
    if (isFollowing.value) await http.delete(`/follows/${userId.value}`, config)
    else await http.post(`/follows/${userId.value}`, null, config)
    isFollowing.value = !isFollowing.value
    stats.value = dataOf(await http.get(`/users/${userId.value}/statistics`))
    if (loaded.followers) {
      followerList.value = dataOf<DataRow[]>(await http.get(`/users/${userId.value}/followers`))
    }
    ElMessage.success(isFollowing.value ? '已关注' : '已取消关注')
  } finally {
    followBusy.value = false
  }
}

onMounted(load)
watch(() => route.params.id, load)
</script>

<template>
  <div class="page profile-page">
    <section class="profile-hero">
      <UserAvatar :name="profileName" :size="92" />
      <div class="hero-main">
        <div class="name-row">
          <h1>{{ profile.nickname }}</h1>
          <span>@{{ profile.username }}</span>
        </div>
        <p>{{ profileBio }}</p>
      </div>
      <el-button
        v-if="auth.loggedIn && !isSelf"
        :type="isFollowing ? 'default' : 'primary'"
        :loading="followBusy"
        @click="toggleFollow">
        {{ isFollowing ? '已关注' : '关注' }}
      </el-button>
    </section>

    <div class="stats-grid" aria-label="用户统计">
      <button class="stat-card clickable" @click="activeTab = 'followers'; loadRelations('followers')">
        <b>{{ value(stats, 'followerCount', 'follower_count') }}</b><span>粉丝</span>
      </button>
      <button class="stat-card clickable" @click="activeTab = 'following'; loadRelations('following')">
        <b>{{ value(stats, 'followingCount', 'following_count') }}</b><span>关注</span>
      </button>
      <div class="stat-card"><b>{{ value(stats, 'receivedLikeCount', 'received_like_count') }}</b><span>获赞</span></div>
      <div class="stat-card"><b>{{ value(stats, 'receivedPlayCount', 'received_play_count') }}</b><span>播放</span></div>
      <div class="stat-card"><b>{{ value(stats, 'receivedFavoriteCount', 'received_favorite_count') }}</b><span>收藏</span></div>
      <div class="stat-card"><b>{{ value(stats, 'receivedShareCount', 'received_share_count') }}</b><span>转发</span></div>
      <div class="stat-card"><b>{{ value(stats, 'receivedCommentCount', 'received_comment_count') }}</b><span>评论</span></div>
    </div>

    <el-tabs v-model="activeTab" class="profile-tabs" @tab-change="onTabChange">
      <el-tab-pane label="公开作品" name="works">
        <div v-if="videos.length" class="video-grid">
          <VideoCard v-for="video in videos" :key="video.id" :video="video" :show-author="false" />
        </div>
        <EmptyState v-else icon="video" title="暂无公开作品" description="这个作者还没有发布作品。" />
      </el-tab-pane>

      <el-tab-pane :label="`关注 ${value(stats, 'followingCount', 'following_count')}`" name="following">
        <div v-if="followingList.length" class="user-list">
          <router-link v-for="user in followingList" :key="user.id" :to="`/users/${user.id}`" class="user-row">
            <UserAvatar :name="user.nickname" :size="46" />
            <div class="user-info">
              <strong>{{ user.nickname }}</strong>
              <span>@{{ user.username }}</span>
              <p>{{ user.bio || '这个人还没有填写简介。' }}</p>
            </div>
            <time>{{ fmt(user.followedAt || user.followed_at) }}</time>
          </router-link>
        </div>
        <EmptyState v-else icon="users" title="还没有关注任何人" />
      </el-tab-pane>

      <el-tab-pane :label="`粉丝 ${value(stats, 'followerCount', 'follower_count')}`" name="followers">
        <div v-if="followerList.length" class="user-list">
          <router-link v-for="user in followerList" :key="user.id" :to="`/users/${user.id}`" class="user-row">
            <UserAvatar :name="user.nickname" :size="46" />
            <div class="user-info">
              <strong>{{ user.nickname }}</strong>
              <span>@{{ user.username }}</span>
              <p>{{ user.bio || '这个人还没有填写简介。' }}</p>
            </div>
            <time>{{ fmt(user.followedAt || user.followed_at) }}</time>
          </router-link>
        </div>
        <EmptyState v-else icon="users" title="还没有粉丝" />
      </el-tab-pane>
    </el-tabs>
  </div>
</template>

<style scoped>
.profile-hero {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr) auto;
  gap: 22px;
  align-items: center;
  padding: 30px;
  border: 1px solid var(--line);
  border-radius: 20px;
  background: var(--surface);
}
.hero-main { min-width: 0; }
.name-row {
  display: flex;
  align-items: baseline;
  gap: 10px;
  min-width: 0;
}
h1 {
  margin: 0;
  color: var(--text);
  font-size: clamp(26px, 3vw, 34px);
  font-weight: 650;
  letter-spacing: -.025em;
}
.name-row span { color: var(--muted); font-size: 14px; }
.hero-main p {
  max-width: 680px;
  margin: 10px 0 0;
  color: var(--text-secondary);
  line-height: 1.7;
  overflow-wrap: anywhere;
}
.stats-grid {
  display: grid;
  grid-template-columns: repeat(7, minmax(0, 1fr));
  gap: 10px;
  margin: 18px 0 30px;
}
.stat-card {
  display: block;
  min-width: 0;
  padding: 17px 12px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  color: inherit;
  text-align: center;
}
button.stat-card { cursor: pointer; font: inherit; }
.stat-card.clickable:hover { border-color: var(--brand); }
.stat-card b {
  display: block;
  color: var(--text);
  font-size: 21px;
  font-weight: 650;
  font-variant-numeric: tabular-nums;
}
.stat-card span {
  display: block;
  margin-top: 5px;
  color: var(--muted);
  font-size: 12px;
}
.user-list { display: grid; gap: 10px; }
.user-row {
  display: grid;
  grid-template-columns: auto minmax(0, 1fr) auto;
  gap: 13px;
  align-items: center;
  padding: 15px 17px;
  border: 1px solid var(--line);
  border-radius: var(--radius-card);
  background: var(--surface);
  transition: border-color .16s ease, transform .16s ease;
}
.user-row:hover { transform: translateY(-1px); border-color: var(--brand); }
.user-info { min-width: 0; display: grid; gap: 2px; }
.user-info strong { color: var(--text); font-size: 14px; }
.user-info > span { color: var(--muted); font-size: 12px; }
.user-info p {
  overflow: hidden;
  margin: 3px 0 0;
  color: var(--muted);
  font-size: 13px;
  text-overflow: ellipsis;
  white-space: nowrap;
}
time { color: var(--muted-light); font-size: 12px; white-space: nowrap; }
@media (max-width: 900px) {
  .stats-grid { grid-template-columns: repeat(4, 1fr); }
}
@media (max-width: 640px) {
  .profile-hero { grid-template-columns: auto 1fr; padding: 22px; }
  .profile-hero .el-button { grid-column: 1 / -1; }
  .stats-grid { grid-template-columns: repeat(2, 1fr); }
  .user-row { grid-template-columns: auto 1fr; }
  .user-row time { grid-column: 2; }
}
</style>
