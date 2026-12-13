/**
 * goalService.js
 * Frontend REST client for Goals and progress tracking via Spring Boot.
 */

import { INITIAL_GOALS } from '../data/mockData';
import { authService } from './authService';

const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080/api/v1';

const getHeaders = (extra = {}) => ({
  'Content-Type': 'application/json',
  'Accept': 'application/json',
  ...authService.getAuthHeaders(),
  ...extra,
});

export const goalService = {
  getAll: async () => {
    try {
      const response = await fetch(`${BASE_URL}/goals`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data || [] };
    } catch (error) {
      console.warn('Backend goals unavailable, using fallback goals:', error.message);
      return { isLive: false, data: INITIAL_GOALS };
    }
  },

  getById: async (id) => {
    try {
      const response = await fetch(`${BASE_URL}/goals/${id}`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to fetch goal:', error.message);
      return { isLive: false, error: error.message };
    }
  },

  getTasks: async (id) => {
    try {
      const response = await fetch(`${BASE_URL}/goals/${id}/tasks`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data || [] };
    } catch (error) {
      console.warn('Failed to fetch goal tasks:', error.message);
      return { isLive: false, data: [] };
    }
  },

  create: async (goalData) => {
    try {
      const response = await fetch(`${BASE_URL}/goals`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify(goalData),
      });

      if (!response.ok) {
        const errJson = await response.json().catch(() => null);
        throw new Error(errJson?.message || `HTTP error ${response.status}`);
      }

      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to create goal:', error.message);
      return { isLive: false, error: error.message };
    }
  },

  update: async (id, goalData) => {
    try {
      const response = await fetch(`${BASE_URL}/goals/${id}`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify(goalData),
      });

      if (!response.ok) {
        const errJson = await response.json().catch(() => null);
        throw new Error(errJson?.message || `HTTP error ${response.status}`);
      }

      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to update goal:', error.message);
      return { isLive: false, error: error.message };
    }
  },

  updateStatus: async (id, status) => {
    try {
      const response = await fetch(`${BASE_URL}/goals/${id}/status?status=${status}`, {
        method: 'PATCH',
        headers: getHeaders(),
      });

      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to update goal status:', error.message);
      return { isLive: false, error: error.message };
    }
  },

  delete: async (id) => {
    try {
      const response = await fetch(`${BASE_URL}/goals/${id}`, {
        method: 'DELETE',
        headers: getHeaders(),
      });
      return { isLive: response.ok };
    } catch (error) {
      console.warn('Failed to delete goal:', error.message);
      return { isLive: false };
    }
  },
};
