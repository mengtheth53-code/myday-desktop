/**
 * categoryService.js
 * Frontend REST client for managing categories and tags via Spring Boot.
 */

import { INITIAL_CATEGORIES } from '../data/mockData';
import { authService } from './authService';

const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080/api/v1';

const getHeaders = (extra = {}) => ({
  'Content-Type': 'application/json',
  'Accept': 'application/json',
  ...authService.getAuthHeaders(),
  ...extra,
});

export const categoryService = {
  getAll: async () => {
    try {
      const response = await fetch(`${BASE_URL}/categories`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data || INITIAL_CATEGORIES };
    } catch (error) {
      console.warn('Backend categories unavailable, falling back to initial categories:', error.message);
      return { isLive: false, data: INITIAL_CATEGORIES };
    }
  },

  create: async (categoryData) => {
    try {
      const response = await fetch(`${BASE_URL}/categories`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify(categoryData),
      });

      if (!response.ok) {
        const errJson = await response.json().catch(() => null);
        throw new Error(errJson?.message || `HTTP error ${response.status}`);
      }

      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to create category on backend:', error.message);
      return { isLive: false, data: null, error: error.message };
    }
  },
};
