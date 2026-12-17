<script setup>
import Header from './components/Header.vue';
import Sidebar from './components/Sidebar.vue';
import Breadcrumb from './components/Breadcrumb.vue';
import { isSidebarOpen } from './store/sidebar';
</script>

<template>
  <div id="app">
    <Header />
    <div class="content-wrapper">
      <Sidebar :class="{ 'collapsed': !isSidebarOpen }" />
      <main :class="{ 'full-width': !isSidebarOpen }">
        <Breadcrumb />
        <router-view />
      </main>
    </div>
  </div>
</template>

<style>
@import './style.css';

#app {
  display: flex;
  flex-direction: column;
  height: 100vh;
  overflow: hidden;
}

.content-wrapper {
  display: flex;
  flex-grow: 1;
  overflow: hidden;
  transition: margin-left 0.3s ease;
}

.sidebar {
  width: 250px;
  flex-shrink: 0;
  transition: margin-left 0.3s ease;
  margin-left: 0;
  overflow-x: hidden;
  background-color: #fbfbfb;
}

.sidebar.collapsed {
  margin-left: -250px;
}

main {
  flex-grow: 1;
  overflow-y: auto;
  padding: 20px;
}
</style>
