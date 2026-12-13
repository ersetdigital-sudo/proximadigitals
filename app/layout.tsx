import type { Metadata } from "next";
import Script from "next/script";
import { Red_Hat_Text, Unbounded } from "next/font/google";
import "./globals.css";

const poppins = Unbounded({
  subsets: ["latin"],
  weight: ["700", "800", "900"],
  variable: "--font-poppins",
  display: "swap",
});

const beVietnam = Red_Hat_Text({
  subsets: ["latin"],
  weight: ["400", "500", "600", "700"],
  variable: "--font-be-vietnam-pro",
  display: "swap",
});

export const metadata: Metadata = {
  title: "Altiora Globals",
  description:
    "Isi ulang, tagihan, dan voucher game dengan total yang tampil sebelum bayar via QRIS.",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="id" className={`${poppins.variable} ${beVietnam.variable}`}>
      <body>
        {children}
        <Script src="/altioraglobals.js?v=2" strategy="afterInteractive" />
      </body>
    </html>
  );
}
