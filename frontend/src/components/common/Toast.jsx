import React, { useEffect } from 'react';
import { CheckCircle2, AlertCircle, Info, X, RefreshCw } from 'lucide-react';

export function Toast({ toast, onClose }) {
  useEffect(() => {
    if (!toast) return;
    const duration = toast.duration || (toast.type === 'error' ? 5000 : 3500);
    const timer = setTimeout(() => {
      onClose();
    }, duration);
    return () => clearTimeout(timer);
  }, [toast, onClose]);

  if (!toast) return null;

  const isError = toast.type === 'error';
  const isInfo = toast.type === 'info';

  return (
    <div className="fixed bottom-5 right-5 z-50 max-w-sm w-full p-4 pointer-events-auto transition-all duration-200 ease-out animate-in fade-in slide-in-from-bottom-4">
      <div
        className={`flex items-start gap-3 p-3.5 rounded-xl border shadow-lg backdrop-blur-xs ${
          isError
            ? 'bg-rose-900/90 text-white border-rose-700/80'
            : isInfo
            ? 'bg-slate-900/90 text-white border-slate-700/80'
            : 'bg-slate-900/95 text-white border-slate-800'
        }`}
      >
        <div className="shrink-0 mt-0.5">
          {isError ? (
            <AlertCircle className="w-5 h-5 text-rose-400" />
          ) : isInfo ? (
            <Info className="w-5 h-5 text-sky-400" />
          ) : (
            <CheckCircle2 className="w-5 h-5 text-emerald-400" />
          )}
        </div>

        <div className="flex-1 min-w-0">
          <p className="text-xs font-medium leading-relaxed">{toast.message}</p>
          {toast.action && (
            <button
              type="button"
              onClick={() => {
                toast.action.onClick();
                onClose();
              }}
              className="mt-2 inline-flex items-center gap-1.5 px-2.5 py-1 text-xs font-semibold rounded-md bg-white/20 hover:bg-white/30 text-white transition-colors"
            >
              <RefreshCw className="w-3 h-3" />
              <span>{toast.action.label || 'Retry'}</span>
            </button>
          )}
        </div>

        <button
          type="button"
          onClick={onClose}
          className="shrink-0 text-white/60 hover:text-white p-1 rounded-md transition-colors"
          aria-label="Close notification"
        >
          <X className="w-4 h-4" />
        </button>
      </div>
    </div>
  );
}
