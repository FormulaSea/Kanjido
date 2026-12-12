import Svg, { Circle, Path, Rect } from 'react-native-svg';

export type IconName =
  | 'home' | 'layers' | 'repeat' | 'pen' | 'search' | 'chevronRight' | 'chevronLeft' | 'close'
  | 'play' | 'flame' | 'bookmark' | 'volume' | 'undo' | 'check' | 'x' | 'lock';

export function Icon({ name, size = 20, color, strokeWidth = 1.8 }: { name: IconName; size?: number; color: string; strokeWidth?: number }) {
  const s = { stroke: color, strokeWidth, fill: 'none', strokeLinecap: 'round' as const, strokeLinejoin: 'round' as const };
  return (
    <Svg width={size} height={size} viewBox="0 0 24 24">
      {name === 'home' && <Path {...s} d="M3 10.5 12 3l9 7.5V20a1 1 0 0 1-1 1h-5v-6h-6v6H4a1 1 0 0 1-1-1z" />}
      {name === 'layers' && (
        <>
          <Path {...s} d="m12 2 10 5-10 5L2 7z" />
          <Path {...s} d="m2 17 10 5 10-5" />
          <Path {...s} d="m2 12 10 5 10-5" />
        </>
      )}
      {name === 'repeat' && (
        <>
          <Path {...s} d="M17 2l4 4-4 4" />
          <Path {...s} d="M3 11V9a4 4 0 0 1 4-4h14" />
          <Path {...s} d="M7 22l-4-4 4-4" />
          <Path {...s} d="M21 13v2a4 4 0 0 1-4 4H3" />
        </>
      )}
      {name === 'pen' && (
        <>
          <Path {...s} d="M12 20h9" />
          <Path {...s} d="M16.5 3.5a2.1 2.1 0 0 1 3 3L7 19l-4 1 1-4z" />
        </>
      )}
      {name === 'search' && (
        <>
          <Circle {...s} cx={11} cy={11} r={7} />
          <Path {...s} d="m20 20-3.5-3.5" />
        </>
      )}
      {name === 'chevronRight' && <Path {...s} d="m9 18 6-6-6-6" />}
      {name === 'chevronLeft' && <Path {...s} d="m15 18-6-6 6-6" />}
      {(name === 'close' || name === 'x') && <Path {...s} d="M6 6l12 12M18 6 6 18" />}
      {name === 'play' && <Path d="M8 5v14l11-7z" fill={color} />}
      {name === 'flame' && <Path {...s} d="M12 3c1 4 5 5 5 10a5 5 0 0 1-10 0c0-3 2-4 2-6 1 1 2 2 3 2 0-2-1-4 0-6z" />}
      {name === 'bookmark' && <Path {...s} d="M6 3h12v18l-6-4-6 4z" />}
      {name === 'volume' && (
        <>
          <Path {...s} d="M11 5 6 9H2v6h4l5 4z" />
          <Path {...s} d="M15.5 8.5a5 5 0 0 1 0 7" />
          <Path {...s} d="M18.5 5.5a9 9 0 0 1 0 13" />
        </>
      )}
      {name === 'undo' && (
        <>
          <Path {...s} d="M9 14 4 9l5-5" />
          <Path {...s} d="M4 9h10.5a5.5 5.5 0 0 1 0 11H11" />
        </>
      )}
      {name === 'check' && <Path {...s} d="M5 12.5 10 17 19 7" />}
      {name === 'lock' && (
        <>
          <Rect {...s} x={5} y={11} width={14} height={10} rx={2} />
          <Path {...s} d="M8 11V7a4 4 0 0 1 8 0v4" />
        </>
      )}
    </Svg>
  );
}
