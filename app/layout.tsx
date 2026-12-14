import type { Metadata } from "next";
import Script from "next/script";
import { Epilogue, Hanken_Grotesk } from "next/font/google";
import "./globals.css";

const epilogue = Epilogue({
  subsets: ["latin"],
  weight: ["600", "700", "800"],
  variable: "--font-head",
  display: "swap",
});

const hanken = Hanken_Grotesk({
  subsets: ["latin"],
  weight: ["400", "500", "600", "700", "800"],
  variable: "--font-body",
  display: "swap",
});

export const metadata: Metadata = {
  title: "Vitaria Digital Topup",
  description:
    "Isi ulang, tagihan, dan voucher game dengan total yang tampil sebelum bayar via QRIS.",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="id" className={`${epilogue.variable} ${hanken.variable}`}>
      <body>
        {children}
        <Script src="/vitariadigitaltopup.js?v=1" strategy="afterInteractive" />
      </body>
    </html>
  );
}
