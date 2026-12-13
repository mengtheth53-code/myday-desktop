/**
 * telegramService.js
 * Frontend REST API client for Telegram Bot Reminders & Account Linking.
 */

import { authService } from './authService';

const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080/api/v1';

const getHeaders = (extra = {}) => ({
  'Content-Type': 'application/json',
  Accept: 'application/json',
  ...authService.getAuthHeaders(),
  ...extra,
});

export const telegramService = {
  /**
   * Fetch current Telegram connection status for the logged-in user
   */
  getStatus: async () => {
    try {
      const response = await fetch(`${BASE_URL}/telegram/status`, {
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { isLive: true, data: json.data };
    } catch (error) {
      console.warn('Failed to fetch Telegram status:', error.message);
      return {
        isLive: false,
        data: {
          configured: false,
          botUsername: 'MyDayReminderBot',
          isLinked: false,
          telegramUsername: null,
          telegramChatId: null,
          linkedAt: null,
        },
      };
    }
  },

  /**
   * Generate an expiring, single-use linking code and deep link
   */
  generateLinkCode: async () => {
    try {
      const response = await fetch(`${BASE_URL}/telegram/generate-link-code`, {
        method: 'POST',
        headers: getHeaders(),
      });
      if (!response.ok) throw new Error(`HTTP error ${response.status}`);
      const json = await response.json();
      return { success: true, data: json.data };
    } catch (error) {
      return { success: false, error: error.message };
    }
  },

  /**
   * Manually verify / link code (useful in dev/test)
   */
  verifyCode: async (code, chatId, telegramUsername) => {
    try {
      const response = await fetch(`${BASE_URL}/telegram/verify-code`, {
        method: 'POST',
        headers: getHeaders(),
        body: JSON.stringify({ code, chatId, telegramUsername }),
      });
      const json = await response.json();
      if (!response.ok) throw new Error(json.message || 'Verification failed');
      return { success: true, data: json.data };
    } catch (error) {
      return { success: false, error: error.message };
    }
  },

  /**
   * Send a test message to user's Telegram chat
   */
  sendTestMessage: async () => {
    try {
      const response = await fetch(`${BASE_URL}/telegram/test`, {
        method: 'POST',
        headers: getHeaders(),
      });
      const json = await response.json();
      if (!response.ok) throw new Error(json.message || 'Failed to send test message');
      return { success: true, data: json.data };
    } catch (error) {
      return { success: false, error: error.message };
    }
  },

  /**
   * Disconnect Telegram account
   */
  unlink: async () => {
    try {
      const response = await fetch(`${BASE_URL}/telegram/unlink`, {
        method: 'POST',
        headers: getHeaders(),
      });
      const json = await response.json();
      if (!response.ok) throw new Error(json.message || 'Failed to unlink');
      return { success: true, data: json.data };
    } catch (error) {
      return { success: false, error: error.message };
    }
  },
};
