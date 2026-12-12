import { Tabs } from 'expo-router/js-tabs';
import { TabBar } from '@/components/TabBar';
import { useTheme } from '@/theme/useTheme';

export default function TabLayout() {
  const t = useTheme();
  return (
    <Tabs tabBar={(props) => <TabBar {...props} />} screenOptions={{ headerShown: false, sceneStyle: { backgroundColor: t.bg } }}>
      <Tabs.Screen name="index" options={{ title: 'Bugün' }} />
      <Tabs.Screen name="levels" options={{ title: 'Seviyeler' }} />
      <Tabs.Screen name="review" options={{ title: 'Tekrar' }} />
      <Tabs.Screen name="practice" options={{ title: 'Yazılış' }} />
      <Tabs.Screen name="kanji/[char]" options={{ href: null }} />
      <Tabs.Screen name="sentences/[char]" options={{ href: null }} />
      <Tabs.Screen name="session" options={{ href: null }} />
      <Tabs.Screen name="profile" options={{ href: null }} />
    </Tabs>
  );
}
