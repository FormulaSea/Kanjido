import { Pressable, View } from 'react-native';
import type { BottomTabBarProps } from 'expo-router/js-tabs';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { useTheme } from '@/theme/useTheme';
import { FONTS } from '@/theme/themes';
import { Icon, type IconName } from './Icon';
import { T } from './T';

const TABS: { name: string; label: string; icon: IconName }[] = [
  { name: 'index', label: 'Bugün', icon: 'home' },
  { name: 'levels', label: 'Seviyeler', icon: 'layers' },
  { name: 'review', label: 'Tekrar', icon: 'repeat' },
  { name: 'practice', label: 'Yazılış', icon: 'pen' },
];

/** Gizli rotaların hangi sekmeye ait sayılacağı. */
const PARENT: Record<string, string> = {
  'kanji/[char]': 'levels',
  'sentences/[char]': 'levels',
  session: 'index',
};

export function TabBar({ state, navigateToTab }: BottomTabBarProps) {
  const t = useTheme();
  const insets = useSafeAreaInsets();
  const current = state.routes[state.index]?.name;
  const active = PARENT[current] ?? current;
  return (
    <View style={{ flexDirection: 'row', borderTopWidth: 1, borderTopColor: t.line, backgroundColor: t.bg, paddingTop: 8, paddingBottom: Math.max(insets.bottom, 10) }}>
      {TABS.map((tab) => {
        const on = tab.name === active;
        const color = on ? t.ink : t.sl;
        return (
          <Pressable
            key={tab.name}
            accessibilityRole="tab"
            accessibilityState={{ selected: on }}
            accessibilityLabel={tab.label}
            onPress={() => {
              const route = state.routes.find((r) => r.name === tab.name);
              if (route) navigateToTab(route.key);
            }}
            style={{ flex: 1, alignItems: 'center', gap: 4, minHeight: 48 }}
          >
            <View style={{ width: 52, height: 28, borderRadius: 10, alignItems: 'center', justifyContent: 'center', backgroundColor: on ? t.surface2 : 'transparent' }}>
              <Icon name={tab.icon} color={color} />
            </View>
            <T v="nav" style={{ color, fontFamily: on ? FONTS.sansSemi : FONTS.sansMedium }}>{tab.label}</T>
          </Pressable>
        );
      })}
    </View>
  );
}
