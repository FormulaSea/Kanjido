import { useMemo } from 'react';
import { useApp } from '@/store/app';
import { resolveTheme, type Theme } from './themes';

export function useTheme(): Theme {
  const id = useApp((s) => s.theme);
  const accent = useApp((s) => s.accent);
  return useMemo(() => resolveTheme(id, accent), [id, accent]);
}
