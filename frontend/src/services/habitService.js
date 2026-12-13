/**
 * habitService.js
 * Frontend REST client for habits and streak tracking via Spring Boot.
 */

import { INITIAL_HABITS } from '../data/mockData';
import { authService } from './authService';

const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080/api/v1';

const getHeaders = (extra = {}) => ({
  'Content-Type': 'application/json',
  'Accept': 'application/json',
  ...authService.getAuthHeaders(),
  ...extra,
});

export const habitService = {
  getAll: async () => {
    try {
      const response = await fetch(`${BASE_URL}/habits`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data || [] };
    } catch (error) {
      console.warn('Backend habits unavailable, using fallback habits:', error.message);
      return { isLive: false, data: INITIAL_HABITS };
    }
  },

  create: async (habitData) => {
    try {
      const response = await fetch(`${BASE_URL}/habits`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify(habitData),
      });

      if (!response.ok) {
        const errJson = await response.json().catch(() => null);
        throw new Error(errJson?.message || `HTTP error ${response.status}`);
      }

      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to create habit:', error.message);
      return { isLive: false, error: error.message };
    }
  },

  update: async (id, habitData) => {
    try {
      const response = await fetch(`${BASE_URL}/habits/${id}`, {
        method: 'PUT',
        headers: getHeaders(),
        body: JSON.stringify(habitData),
      });

      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to update habit:', error.message);
      return { isLive: false, error: error.message };
    }
  },

  delete: async (id) => {
    try {
      const response = await fetch(`${BASE_URL}/habits/${id}`, {
        method: 'DELETE',
        headers: getHeaders(),
      });
      return { isLive: response.ok };
    } catch (error) {
      console.warn('Failed to delete habit:', error.message);
      return { isLive: false };
    }
  },

  /**
   * Toggle completion for today.
   * If completed -> delete completion record.
   * If not completed -> post completion record.
   */
  toggleToday: async (habitId, isCurrentlyCompleted) => {
    const todayStr = new Date().toISOString().split('T')[0];

    try {
      let response;
      if (isCurrentlyCompleted) {
        response = await fetch(`${BASE_URL}/habits/${habitId}/completions/${todayStr}`, {
          method: 'DELETE',
          headers: getHeaders(),
        });
      } else {
        response = await fetch(`${BASE_URL}/habits/${habitId}/completions`, {
          method: 'POST',
          headers: getHeaders(),
          body: JSON.stringify({ date: todayStr }),
        });
      }

      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to toggle habit completion on backend:', error.message);
      return { isLive: false };
    }
  },
};
