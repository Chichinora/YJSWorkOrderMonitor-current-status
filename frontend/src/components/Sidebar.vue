<template>
  <aside class="sidebar">
    <nav class="sidebar-nav">
      <ul>
        <li>
          <router-link to="/">首頁</router-link>
        </li>
        <li class="menu-group">
          <button
            class="menu-toggle"
            type="button"
            :aria-expanded="isWorkOrderMenuOpen"
            @click="isWorkOrderMenuOpen = !isWorkOrderMenuOpen"
          >
            工單監控 <span aria-hidden="true">{{ isWorkOrderMenuOpen ? '⌄' : '›' }}</span>
          </button>
          <ul v-if="isWorkOrderMenuOpen" class="submenu">
            <li>
              <router-link to="/current-status">現況監控</router-link>
            </li>
          </ul>
        </li>
        <li>
          <router-link to="/standard-management">標準管理</router-link>
        </li>
      </ul>
    </nav>
  </aside>
</template>

<script setup>
import { ref } from 'vue';

const isWorkOrderMenuOpen = ref(false);
</script>

<style scoped>
.sidebar {
  width: 250px;
  background-color: #fbfbfb;
  padding: 20px 0;
  box-shadow: 0 4px 4px rgba(0, 0, 0, 0.1);
  height: 100%;
}

.sidebar-nav ul {
  list-style: none;
  padding: 0;
  margin: 0;
}

.sidebar-nav li a {
  display: block;
  color: #B65C1F;
  font-family: 'Inter', sans-serif;
  font-size: 22px;
  padding: 10px 20px;
  text-decoration: none;
  transition: background-color 0.3s ease;
}

.menu-toggle {
  align-items: center;
  background: none;
  border: 0;
  color: #B65C1F;
  cursor: pointer;
  display: flex;
  font-family: 'Inter', sans-serif;
  font-size: 22px;
  justify-content: space-between;
  padding: 10px 20px;
  text-align: left;
  width: 100%;
}

.menu-toggle:hover {
  background-color: #efefef;
}

.submenu {
  background-color: #f4f4f4;
}

.submenu li a {
  font-size: 18px;
  padding-left: 42px;
}

.sidebar-nav li a:hover {
  background-color: #efefef;
}

.sidebar-nav li a.router-link-exact-active {
    background-color: #e4e4e4;
}
</style>
