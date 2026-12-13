import React from 'react';
import { Menu, Plus, UserCheck } from 'lucide-react';

export function TopNavbar({
  onOpenSidebar,
  onOpenAddTask,
  onOpenAuth,
  currentUser,
  completedCount,
  totalCount,
}) {
  return (
    <header className="sticky top-0 z-30 bg-white/80 backdrop-blur-md border-b border-slate-200 px-4 sm:px-6 py-3">
      <div className="flex items-center justify-between gap-4">
        {/* Mobile menu toggle + Page title */}
        <div className="flex items-center gap-3">
          <button
            onClick={onOpenSidebar}
            className="lg:hidden p-2 -ml-2 text-slate-600 hover:text-slate-900 hover:bg-slate-100 rounded-lg"
            aria-label="Open sidebar"
          >
            <Menu className="w-5 h-5" />
          </button>
          <div>
            <h1 className="text-lg font-bold text-slate-900 tracking-tight leading-tight">
              Today's Overview
            </h1>
            <p className="text-xs text-slate-500 hidden sm:block">
              {completedCount} of {totalCount} tasks completed
            </p>
          </div>
        </div>

        {/* Action Controls */}
        <div className="flex items-center gap-2 sm:gap-3">
          {/* User Account / Auth button */}
          <button
            type="button"
            onClick={onOpenAuth}
            className="flex items-center gap-1.5 px-2.5 py-1.5 rounded-lg border border-slate-200 hover:border-slate-300 text-xs font-semibold text-slate-700 bg-white hover:bg-slate-50 transition-colors"
            title="Account and authentication"
          >
            <UserCheck className="w-3.5 h-3.5 text-indigo-600" />
            <span className="hidden md:inline">{currentUser?.fullName || currentUser?.username || 'Account'}</span>
          </button>

          <button
            onClick={onOpenAddTask}
            className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-lg bg-indigo-600 hover:bg-indigo-700 text-white text-sm font-semibold shadow-sm hover:shadow transition-all active:scale-98"
          >
            <Plus className="w-4 h-4 stroke-[2.5]" />
            <span className="hidden xs:inline">Add Task</span>
          </button>
        </div>
      </div>
    </header>
  );
}
