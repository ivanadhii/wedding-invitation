import React, { useEffect, useState } from "react";
import dynamic from "next/dynamic";

// ✅ Import komponen Spline hanya di sisi client (non-SSR)
const Spline = dynamic(() => import("@splinetool/react-spline"), {
  ssr: false,
  loading: () => (
    <div className="absolute inset-0 flex items-center justify-center text-gray-500">
      Loading 3D scene...
    </div>
  ),
});

export default function Home() {
  const [timeLeft, setTimeLeft] = useState({});
  const targetDate = new Date("2025-11-08T00:00:00");

  useEffect(() => {
    const updateCountdown = () => {
      const diff = targetDate - new Date();
      if (diff <= 0) {
        setTimeLeft({
          days: 0,
          hours: 0,
          minutes: 0,
          seconds: 0,
          milliseconds: 0,
        });
        return;
      }

      const days = Math.floor(diff / (1000 * 60 * 60 * 24));
      const hours = Math.floor((diff / (1000 * 60 * 60)) % 24);
      const minutes = Math.floor((diff / (1000 * 60)) % 60);
      const seconds = Math.floor((diff / 1000) % 60);
      const milliseconds = Math.floor(diff % 1000);

      setTimeLeft({ days, hours, minutes, seconds, milliseconds });
    };

    const interval = setInterval(updateCountdown, 50);
    return () => clearInterval(interval);
  }, []);

  return (
    <div className="relative min-h-screen bg-cream text-center overflow-hidden font-body text-mahogany flex flex-col items-center justify-start">
      {/* ✅ 3D background elegan (aman untuk SSR) */}
      <div className="absolute inset-0 -z-10 opacity-40">
        <Spline scene="https://prod.spline.design/zz3YyzT7K5xCjKfw/scene.splinecode" />
      </div>

      {/* Gradient overlay */}
      <div className="absolute inset-0 -z-10 bg-gradient-to-b from-[#f5e9d3cc] via-[#f5e9d3ee] to-[#f5e9d3]" />

      {/* Konten utama */}
      <main className="w-full max-w-3xl px-4 sm:px-6 lg:px-8 mx-auto flex flex-col items-center">
        {/* Salam & Ayat */}
        <section className="pt-12 animate-fadeIn">
          <p className="text-lg text-burgundy font-semibold mb-2">
            بِسْمِ اللهِ الرَّحْمٰنِ الرَّحِيْمِ
          </p>
          <p className="text-lg italic text-mahogany leading-relaxed">
            “Dan segala sesuatu Kami ciptakan berpasang-pasangan agar kamu
            mengingat kebesaran Allah.”
            <br />
            <span className="text-sm">(QS Az-Zariyat : 49)</span>
          </p>
          <p className="mt-8 text-lg text-mahogany">
            Assalamu’alaikum warahmatullahi wabarakatuh
          </p>
        </section>

        {/* Nama */}
        <section className="mt-10 animate-fadeUp">
          <h2 className="text-4xl md:text-5xl font-script text-burgundy drop-shadow-md">
            Nida Salsabila S.T.
          </h2>
          <p className="text-sm text-mahogany mt-2">
            Putri dari Bapak Mulyadi & Ibu Nur Hidayati
          </p>
          <div className="text-5xl font-script text-burgundy mt-4">&</div>
          <h2 className="text-4xl md:text-5xl font-script text-burgundy mt-4">
            Ivan Adhi Pramana S.T.
          </h2>
          <p className="text-sm text-mahogany mt-2">
            Putra dari Bapak Sigit Tri Sulistiyo & Ibu Suratminingsih
          </p>
        </section>

        {/* Countdown */}
        <section className="mt-12 animate-fadeUp">
          <p className="text-2xl font-medium text-cream mb-2">
            Menuju Hari Bahagia
          </p>
          <div
            className="text-3xl md:text-5xl font-bold text-burgundy tracking-wider font-mono text-center"
            style={{ fontVariantNumeric: "tabular-nums" }}
          >
            {String(timeLeft.days || 0).padStart(2, "0")}d :
            {String(timeLeft.hours || 0).padStart(2, "0")}h :
            {String(timeLeft.minutes || 0).padStart(2, "0")}m :
            {String(timeLeft.seconds || 0).padStart(2, "0")}s :
            <span className="text-2xl text-maroon inline-block w-[75px] text-right">
              {String(timeLeft.milliseconds || 0).padStart(3, "0")}ms
            </span>
          </div>
        </section>

        {/* Jadwal & Lokasi */}
        <section className="bg-[#ffffffd8] text-mahogany px-8 py-8 rounded-2xl shadow-lg w-full md:w-4/5 mt-12 backdrop-blur-sm animate-fadeUp mx-auto">
          <h2 className="text-2xl font-semibold text-maroon mb-4">
            Waktu & Lokasi Acara
          </h2>
          <div className="space-y-3 text-center">
            <div>
              <p className="text-lg font-semibold text-burgundy">Akad Nikah</p>
              <p className="text-sm text-mahogany">08.30 - 11.00 WIB</p>
            </div>
            <div>
              <p className="text-lg font-semibold text-burgundy">Resepsi</p>
              <p className="text-sm text-mahogany">13.00 - 19.00 WIB</p>
            </div>
            <div className="pt-4">
              <p className="font-medium text-mahogany">
                AULA YAYASAN DARUL MUTTAQIN
              </p>
              <p className="text-sm text-mahogany italic mt-1 leading-snug">
                Jl. Komp. Departemen Agama, RT.4/RW.3, Kedaung Kali Angke,
                Cengkareng, Jakarta Barat
              </p>
              <a
                href="https://maps.google.com/?q=AULA+YAYASAN+DARUL+MUTTAQIN,+Cengkareng,+Jakarta+Barat"
                target="_blank"
                rel="noopener noreferrer"
                className="inline-block mt-4 bg-burgundy text-cream px-5 py-2 rounded-md hover:bg-maroon transition"
              >
                📍 Buka di Google Maps
              </a>
            </div>
          </div>
        </section>

        {/* RSVP */}
        <section className="bg-[#ffffffd8] text-mahogany px-8 py-8 rounded-2xl shadow-lg w-full md:w-4/5 my-12 backdrop-blur-sm animate-fadeUp mx-auto">
          <h2 className="text-2xl font-semibold mb-4 text-maroon">
            Konfirmasi Kehadiran
          </h2>
          <form
            onSubmit={(e) => {
              e.preventDefault();
              alert("Terima kasih atas konfirmasinya 💌");
            }}
            className="space-y-4"
          >
            <input
              type="text"
              required
              placeholder="Nama Lengkap"
              className="w-full border border-taupe rounded-md px-4 py-2 focus:ring-2 focus:ring-burgundy outline-none"
            />
            <select className="w-full border border-taupe rounded-md px-4 py-2 focus:ring-2 focus:ring-burgundy outline-none">
              <option>Hadir</option>
              <option>Tidak bisa hadir</option>
            </select>
            <textarea
              placeholder="Ucapan / Pesan untuk Ivan & Nida"
              className="w-full border border-taupe rounded-md px-4 py-2 focus:ring-2 focus:ring-burgundy outline-none"
              rows="3"
            ></textarea>
            <button
              type="submit"
              className="w-full bg-burgundy text-cream font-semibold py-2 rounded-md hover:bg-maroon transition"
            >
              Kirim RSVP 💌
            </button>
          </form>
        </section>

        {/* Footer */}
        <footer className="pb-8 text-sm text-mahogany animate-fadeUp">
          <p className="italic">
            Wassalamu’alaikum warahmatullahi wabarakatuh
          </p>
          <p className="mt-3">Yang berbahagia,</p>
          <p className="text-sm mt-1">
            Keluarga Besar Bapak Sigit Tri Sulistiyo & Keluarga Besar Bapak
            Mulyadi
          </p>
          <p className="font-script text-xl text-burgundy mt-2">Ivan & Nida</p>
        </footer>
      </main>
    </div>
  );
}
