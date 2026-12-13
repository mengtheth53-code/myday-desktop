/**
 * taskService.js
 * Frontend REST API client for the Spring Boot backend.
 */

import { storageService } from './storageService';
import { authService } from './authService';

const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080/api/v1';

const getHeaders = (extra = {}) => ({
  'Content-Type': 'application/json',
  'Accept': 'application/json',
  ...authService.getAuthHeaders(),
  ...extra,
});

export const taskService = {
  checkConnection: async () => {
    try {
      const response = await fetch(`${BASE_URL}/tasks`, {
        method: 'GET',
        headers: getHeaders(),
      });
      return response.ok;
    } catch (e) {
      return false;
    }
  },

  getAll: async (params = {}) => {
    const queryParams = new URLSearchParams();
    if (params.status && params.status !== 'ALL') queryParams.append('status', params.status);
    if (params.category && params.category !== 'ALL') queryParams.append('category', params.category);
    if (params.search) queryParams.append('search', params.search);

    const url = `${BASE_URL}/tasks${queryParams.toString() ? '?' + queryParams.toString() : ''}`;
    
    try {
      const response = await fetch(url, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data || [] };
    } catch (error) {
      console.warn('Backend unavailable, falling back to local storage:', error.message);
      return { isLive: false, data: storageService.getTasks() };
    }
  },

  /**
   * Fetch paginated tasks from Spring Boot backend
   */
  getPaged: async ({ page = 0, size = 10, sort = 'dueDate,asc', status, category, search } = {}) => {
    const queryParams = new URLSearchParams({
      page: String(page),
      size: String(size),
      sort,
    });
    if (status && status !== 'ALL') queryParams.append('status', status);
    if (category && category !== 'ALL') queryParams.append('category', category);
    if (search) queryParams.append('search', search);

    try {
      const response = await fetch(`${BASE_URL}/tasks/paged?${queryParams.toString()}`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Backend pagination unavailable:', error.message);
      return { isLive: false, data: null };
    }
  },

  /**
   * Fetch aggregate productivity statistics from /api/v1/dashboard/summary
   */
  getDashboardSummary: async () => {
    try {
      const response = await fetch(`${BASE_URL}/dashboard/summary`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Backend summary unavailable:', error.message);
      return { isLive: false, data: null };
    }
  },

  create: async (taskData) => {
    try {
      const response = await fetch(`${BASE_URL}/tasks`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify({
          title: taskData.title,
          description: taskData.description || null,
          category: taskData.category || 'General',
          priority: taskData.priority || 'MEDIUM',
          status: taskData.status || 'TODO',
          dueDate: taskData.dueDate || null,
          dueTime: taskData.dueTime || null,
          estimatedMinutes: taskData.estimatedMinutes ? Number(taskData.estimatedMinutes) : null,
          goalId: taskData.goalId || null,
          goalTitle: taskData.goalTitle || null,
        }),
      });

      if (!response.ok) {
        const errorJson = await response.json().catch(() => null);
        throw new Error(errorJson?.message || `HTTP error ${response.status}`);
      }

      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Backend unavailable for create, saving locally:', error.message);
      return { isLive: false, data: taskData };
    }
  },

  update: async (id, taskData) => {
    try {
      const response = await fetch(`${BASE_URL}/tasks/${id}`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify({
          title: taskData.title,
          description: taskData.description || null,
          category: taskData.category || 'General',
          priority: taskData.priority || 'MEDIUM',
          status: taskData.status || 'TODO',
          dueDate: taskData.dueDate || null,
          dueTime: taskData.dueTime || null,
          estimatedMinutes: taskData.estimatedMinutes ? Number(taskData.estimatedMinutes) : null,
          goalId: taskData.goalId || null,
          goalTitle: taskData.goalTitle || null,
        }),
      });

      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Backend unavailable for update, saving locally:', error.message);
      return { isLive: false, data: taskData };
    }
  },

  updateStatus: async (id, newStatus) => {
    try {
      const response = await fetch(`${BASE_URL}/tasks/${id}/status`, {
        method: 'PATCH',
        headers: getHeaders(),
        body: JSON.stringify({ status: newStatus }),
      });

      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Backend unavailable for status update, saving locally:', error.message);
      return { isLive: false, data: null };
    }
  },

  delete: async (id) => {
    try {
      const response = await fetch(`${BASE_URL}/tasks/${id}`, {
        method: 'DELETE',
        headers: getHeaders(),
      });
      return { isLive: response.ok };
    } catch (error) {
      console.warn('Backend unavailable for delete, applying locally:', error.message);
      return { isLive: false };
    }
  },
};
