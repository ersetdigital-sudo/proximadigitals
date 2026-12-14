import type { Metadata } from "next";
import Script from "next/script";
import { Kanit, Work_Sans } from "next/font/google";
import "./globals.css";

const kanit = Kanit({
  subsets: ["latin"],
  weight: ["500", "600", "700"],
  variable: "--font-head",
  display: "swap",
});

const work = Work_Sans({
  subsets: ["latin"],
  weight: ["400", "500", "600", "700", "800"],
  variable: "--font-body",
  display: "swap",
});

export const metadata: Metadata = {
  title: "Valoris Digitals",
  description:
    "Isi ulang, tagihan, dan voucher game dengan total yang tampil sebelum bayar via QRIS.",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="id" className={`${kanit.variable} ${work.variable}`}>
      <body>
        {children}
        <Script src="/valorisdigitals.js?v=2" strategy="afterInteractive" />
      </body>
    </html>
  );
}
