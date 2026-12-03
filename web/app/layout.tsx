import type { Metadata, Viewport } from 'next';
import '@fontsource-variable/archivo/wdth.css';
import '@fontsource/instrument-serif/400.css';
import '@fontsource/instrument-serif/400-italic.css';
import '../styles/base.css';
import '../styles/sections.css';

export const metadata: Metadata = {
  title: 'Rayban sunglasses',
  description: 'Red acetate and dark glass, built to be noticed. Explore four frames, see polarized lenses at work and build your pair.',
};

export const viewport: Viewport = {
  themeColor: '#e8100f',
  width: 'device-width',
  initialScale: 1,
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" className="is-loading" data-header="red" suppressHydrationWarning>
      <body>
        <noscript>
          <style>{'html.is-loading{overflow:auto}.loader{display:none}'}</style>
        </noscript>
        {children}
      </body>
    </html>
  );
}
