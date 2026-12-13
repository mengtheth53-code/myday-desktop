import React, { useState } from 'react';
import { Sidebar } from './Sidebar';
import { TopNavbar } from './TopNavbar';

export function Shell({
  children,
  activeTab,
  onSelectTab,
  onOpenAddTask,
  onOpenAuth,
  currentUser = null,
  completedCount,
  totalCount,
  habitsCount,
  goalsCount = 0,
  jobLeadsCount = 0,
  isBackendConnected = false,
}) {
  const [isSidebarOpen, setIsSidebarOpen] = useState(false);

  return (
    <div className="min-h-screen bg-slate-50 flex flex-col lg:flex-row">
      {/* Left Sidebar */}
      <Sidebar
        activeTab={activeTab}
        onSelectTab={onSelectTab}
        user={currentUser}
        isOpen={isSidebarOpen}
        onClose={() => setIsSidebarOpen(false)}
        tasksCount={totalCount}
        todayCount={totalCount - completedCount}
        habitsCount={habitsCount}
        goalsCount={goalsCount}
        jobLeadsCount={jobLeadsCount}
        onOpenAuth={onOpenAuth}
      />

      {/* Main Content Area */}
      <div className="flex-1 lg:pl-64 flex flex-col min-w-0 min-h-screen">
        <TopNavbar
          onOpenSidebar={() => setIsSidebarOpen(true)}
          onOpenAddTask={onOpenAddTask}
          onOpenAuth={onOpenAuth}
          currentUser={currentUser}
          completedCount={completedCount}
          totalCount={totalCount}
          isBackendConnected={isBackendConnected}
        />

        <main className="flex-1 p-4 sm:p-6 lg:p-8 max-w-7xl w-full mx-auto">
          {children}
        </main>
      </div>
    </div>
  );
}
