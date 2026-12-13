import React from 'react';
import {
  Sun,
  Calendar,
  CheckSquare,
  Flame,
  Target,
  BarChart3,
  Settings,
  Sparkles,
  ChevronRight,
  Briefcase,
  Share2,
} from 'lucide-react';

export function Sidebar({
  activeTab = 'today',
  onSelectTab,
  user,
  isOpen,
  onClose,
  tasksCount = 0,
  todayCount = 0,
  habitsCount = 0,
  goalsCount = 0,
  jobLeadsCount = 0,
  onOpenAuth,
}) {
  const navItems = [
    { id: 'today', label: 'Today', icon: Sun, count: todayCount },
    { id: 'planner', label: 'My Planner', icon: Calendar },
    { id: 'tasks', label: 'All Tasks', icon: CheckSquare, count: tasksCount },
    { id: 'habits', label: 'Habits', icon: Flame, count: habitsCount },
    { id: 'goals', label: 'Goals', icon: Target, count: goalsCount },
    { id: 'my-job', label: 'My Job', icon: Briefcase, count: jobLeadsCount },
    { id: 'social', label: 'Social Hub', icon: Share2 },
    { id: 'progress', label: 'Progress', icon: BarChart3 },
    { id: 'settings', label: 'Settings', icon: Settings },
  ];

  return (
    <>
      {/* Mobile backdrop */}
      {isOpen && (
        <div
          className="fixed inset-0 bg-slate-900/40 backdrop-blur-xs z-40 lg:hidden"
          onClick={onClose}
        />
      )}

      <aside
        className={`fixed top-0 bottom-0 left-0 z-50 w-64 bg-white border-r border-slate-200 flex flex-col justify-between transition-transform duration-300 ease-in-out lg:translate-x-0 ${
          isOpen ? 'translate-x-0' : '-translate-x-full'
        }`}
      >
        {/* App Header & Branding */}
        <div>
          <div className="p-5 border-b border-slate-100 flex items-center justify-between">
            <div className="flex items-center gap-3">
              <div className="w-10 h-10 rounded-xl bg-gradient-to-tr from-indigo-600 to-violet-500 flex items-center justify-center text-white shadow-md shadow-indigo-100">
                <Sparkles className="w-5 h-5" />
              </div>
              <div>
                <span className="font-bold text-lg text-slate-900 tracking-tight block">
                  MyDay
                </span>
                <span className="text-[11px] text-slate-500 leading-none">
                  Plan &amp; Build
                </span>
              </div>
            </div>

            {/* Close button for mobile */}
            <button
              onClick={onClose}
              className="lg:hidden p-1.5 text-slate-400 hover:text-slate-600 rounded-lg hover:bg-slate-100"
              aria-label="Close menu"
            >
              ✕
            </button>
          </div>

          {/* Navigation Links */}
          <nav className="p-3 space-y-1">
            <div className="px-3 py-2 text-[11px] font-semibold tracking-wider text-slate-400 uppercase">
              Main Menu
            </div>

            {navItems.map((item) => {
              const Icon = item.icon;
              const isActive = activeTab === item.id;

              return (
                <button
                  key={item.id}
                  onClick={() => {
                    if (onSelectTab) onSelectTab(item.id);
                    if (onClose) onClose();
                  }}
                  className={`w-full flex items-center justify-between px-3 py-2.5 rounded-lg text-sm font-medium transition-colors ${
                    isActive
                      ? 'bg-indigo-50 text-indigo-700 font-semibold'
                      : 'text-slate-600 hover:text-slate-900 hover:bg-slate-50'
                  }`}
                >
                  <div className="flex items-center gap-3">
                    <Icon
                      className={`w-4 h-4 ${
                        isActive ? 'text-indigo-600' : 'text-slate-400'
                      }`}
                    />
                    <span>{item.label}</span>
                  </div>

                  {item.count !== undefined && (
                    <span
                      className={`text-xs px-2 py-0.5 rounded-full ${
                        isActive
                          ? 'bg-indigo-200/60 text-indigo-800 font-bold'
                          : 'bg-slate-100 text-slate-500 font-medium'
                      }`}
                    >
                      {item.count}
                    </span>
                  )}
                </button>
              );
            })}
          </nav>
        </div>

        {/* User Account / Profile Footer */}
        <div className="p-3 border-t border-slate-100">
          <button
            type="button"
            onClick={onOpenAuth}
            className="w-full flex items-center justify-between p-2 rounded-xl hover:bg-slate-50 transition-colors text-left"
            title="Account & Authentication"
          >
            <div className="flex items-center gap-3 min-w-0">
              <div className="w-9 h-9 rounded-full bg-indigo-100 text-indigo-700 font-bold flex items-center justify-center text-sm shrink-0 border border-indigo-200">
                {user?.fullName
                  ? user.fullName.slice(0, 2).toUpperCase()
                  : user?.name
                  ? user.name.slice(0, 2).toUpperCase()
                  : 'MT'}
              </div>
              <div className="min-w-0">
                <p className="text-sm font-semibold text-slate-800 truncate">
                  {user?.fullName || user?.name || user?.username || 'Meng Theth'}
                </p>
                <p className="text-xs text-slate-500 truncate">
                  {user?.email || 'Asia/Phnom_Penh'}
                </p>
              </div>
            </div>
            <ChevronRight className="w-4 h-4 text-slate-400" />
          </button>
        </div>
      </aside>
    </>
  );
}
