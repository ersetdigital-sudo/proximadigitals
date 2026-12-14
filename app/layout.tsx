import type { Metadata } from "next";
import Script from "next/script";
import { Gabarito, Instrument_Sans } from "next/font/google";
import "./globals.css";

const gabarito = Gabarito({
  subsets: ["latin"],
  weight: ["600", "700", "800"],
  variable: "--font-head",
  display: "swap",
});

const instrument = Instrument_Sans({
  subsets: ["latin"],
  weight: ["400", "500", "600", "700"],
  variable: "--font-body",
  display: "swap",
});

export const metadata: Metadata = {
  title: "Proxima Digitals",
  description:
    "Isi ulang, tagihan, dan voucher game dengan total yang tampil sebelum bayar via QRIS.",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="id" className={`${gabarito.variable} ${instrument.variable}`}>
      <body>
        {children}
        <Script src="/proximadigitals.js?v=1" strategy="afterInteractive" />
      </body>
    </html>
  );
}
