/**
 * authService.js
 * Client for user authentication, registration, JWT token storage, and session lifecycle.
 */

const BASE_URL = import.meta.env.VITE_API_BASE_URL || 'http://localhost:8080/api/v1';
const TOKEN_KEY = 'myday_auth_token';
const USER_KEY = 'myday_auth_user';

export const DEFAULT_USER = {
  userId: 1,
  username: 'mengtheth',
  email: 'mengtheth@example.com',
  fullName: 'Meng Theth',
  role: 'ROLE_USER',
  timezone: 'Asia/Phnom_Penh',
};

export const authService = {
  getToken: () => {
    return localStorage.getItem(TOKEN_KEY);
  },

  getUser: () => {
    try {
      const u = localStorage.getItem(USER_KEY);
      return u ? JSON.parse(u) : DEFAULT_USER;
    } catch {
      return DEFAULT_USER;
    }
  },

  isAuthenticated: () => {
    return Boolean(localStorage.getItem(TOKEN_KEY));
  },

  getAuthHeaders: () => {
    const token = localStorage.getItem(TOKEN_KEY);
    return token ? { Authorization: `Bearer ${token}` } : {};
  },

  login: async (usernameOrEmail, password) => {
    try {
      const response = await fetch(`${BASE_URL}/auth/login`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        body: JSON.stringify({
          username: usernameOrEmail,
          usernameOrEmail,
          password,
        }),
      });

      const json = await response.json();
      if (!response.ok) {
        throw new Error(json.message || 'Login failed. Please check your credentials.');
      }

      if (json.data?.accessToken) {
        localStorage.setItem(TOKEN_KEY, json.data.accessToken);
        localStorage.setItem(USER_KEY, JSON.stringify(json.data));
      }

      return { success: true, data: json.data };
    } catch (error) {
      return { success: false, error: error.message };
    }
  },

  register: async (registerPayload) => {
    try {
      const response = await fetch(`${BASE_URL}/auth/register`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        body: JSON.stringify(registerPayload),
      });

      const json = await response.json();
      if (!response.ok) {
        throw new Error(json.message || 'Registration failed.');
      }

      if (json.data?.accessToken) {
        localStorage.setItem(TOKEN_KEY, json.data.accessToken);
        localStorage.setItem(USER_KEY, JSON.stringify(json.data));
      }

      return { success: true, data: json.data };
    } catch (error) {
      return { success: false, error: error.message };
    }
  },

  loginWithTelegramMiniApp: async (initData) => {
    try {
      const response = await fetch(`${BASE_URL}/auth/telegram-mini-app`, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          Accept: 'application/json',
        },
        body: JSON.stringify({ initData }),
      });

      const json = await response.json();
      if (!response.ok) {
        throw new Error(json.message || 'Telegram Web App authentication failed.');
      }

      if (json.data?.accessToken) {
        localStorage.setItem(TOKEN_KEY, json.data.accessToken);
        localStorage.setItem(USER_KEY, JSON.stringify(json.data));
      }

      return { success: true, data: json.data };
    } catch (error) {
      console.warn('Telegram Mini App auth warning:', error.message);
      return { success: false, error: error.message };
    }
  },

  isTelegramMiniApp: () => {
    return Boolean(window.Telegram?.WebApp?.initData);
  },

  autoLoginDefaultUser: async () => {
    // 1. Detect if running inside Telegram Mini App
    if (window.Telegram?.WebApp?.initData) {
      try {
        window.Telegram.WebApp.ready();
        window.Telegram.WebApp.expand();
      } catch (e) {
        // ignore in non-browser context
      }

      const twaRes = await authService.loginWithTelegramMiniApp(window.Telegram.WebApp.initData);
      if (twaRes.success) {
        return;
      }
    }

    // 2. Fallback to standard session
    if (!localStorage.getItem(TOKEN_KEY)) {
      await authService.login('mengtheth', 'password123');
    }
  },

  logout: () => {
    localStorage.removeItem(TOKEN_KEY);
    localStorage.removeItem(USER_KEY);
  },
};
