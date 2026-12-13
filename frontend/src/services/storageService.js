/**
 * storageService.js
 * Centralized local storage management for MyDay.
 * 
 * ARCHITECTURE PRINCIPLE:
 * UI components must NEVER directly interact with `localStorage` or `window.localStorage`.
 * By abstracting storage behind a service layer:
 * 1. We can gracefully handle JSON parse errors or private browsing restrictions.
 * 2. When we integrate the Spring Boot REST API in Phase 5, we only replace this service
 *    implementation without changing a single line of component code.
 */

import { INITIAL_TASKS, INITIAL_HABITS } from '../data/mockData';

const TASKS_STORAGE_KEY = 'myday_tasks_v1';
const HABITS_STORAGE_KEY = 'myday_habits_v1';

export const storageService = {
  /**
   * Load tasks from localStorage, or populate with initial sample tasks if empty.
   */
  getTasks: () => {
    try {
      const data = localStorage.getItem(TASKS_STORAGE_KEY);
      if (!data) {
        return [];
      }
      return JSON.parse(data);
    } catch (error) {
      console.error('Failed to load tasks from localStorage:', error);
      return [];
    }
  },

  /**
   * Persist tasks array to localStorage.
   */
  saveTasks: (tasks) => {
    try {
      localStorage.setItem(TASKS_STORAGE_KEY, JSON.stringify(tasks));
    } catch (error) {
      console.error('Failed to save tasks to localStorage:', error);
    }
  },

  /**
   * Load habits from localStorage, or return empty array if empty.
   */
  getHabits: () => {
    try {
      const data = localStorage.getItem(HABITS_STORAGE_KEY);
      if (!data) {
        return [];
      }
      return JSON.parse(data);
    } catch (error) {
      console.error('Failed to load habits from localStorage:', error);
      return [];
    }
  },

  /**
   * Persist habits array to localStorage.
   */
  saveHabits: (habits) => {
    try {
      localStorage.setItem(HABITS_STORAGE_KEY, JSON.stringify(habits));
    } catch (error) {
      console.error('Failed to save habits to localStorage:', error);
    }
  },

  /**
   * Reset data back to default sample data (helpful for testing & demoing).
   */
  resetToDefaults: () => {
    try {
      localStorage.setItem(TASKS_STORAGE_KEY, JSON.stringify(INITIAL_TASKS));
      localStorage.setItem(HABITS_STORAGE_KEY, JSON.stringify(INITIAL_HABITS));
      return { tasks: INITIAL_TASKS, habits: INITIAL_HABITS };
    } catch (error) {
      console.error('Failed to reset storage:', error);
      return { tasks: INITIAL_TASKS, habits: INITIAL_HABITS };
    }
  },
};
