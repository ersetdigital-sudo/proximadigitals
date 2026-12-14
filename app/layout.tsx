import type { Metadata } from "next";
import Script from "next/script";
import { Plus_Jakarta_Sans } from "next/font/google";
import "./globals.css";

const jakarta = Plus_Jakarta_Sans({
  subsets: ["latin"],
  weight: ["400", "500", "600", "700", "800"],
  variable: "--font-head",
  display: "swap",
});

export const metadata: Metadata = {
  title: "Proxima Digitals",
  description:
    "Isi ulang, tagihan, dan voucher game dengan total yang tampil sebelum bayar via QRIS.",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="id" className={jakarta.variable}>
      <body>
        <link rel="preload" as="image" href="/hero/px-phone.webp" />
        {children}
        <Script src="/proximadigitals.js?v=3" strategy="afterInteractive" />
      </body>
    </html>
  );
}
