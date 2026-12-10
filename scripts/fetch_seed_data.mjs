#!/usr/bin/env node
/**
 * Regenerates the verified, bundled seed data used by Noor AI for offline reading.
 *
 * Source: AlQuran Cloud REST API (https://alquran.cloud/api), an Islamic Network service.
 * Copyright/attribution details are documented in README.md. Run:
 *
 *   node scripts/fetch_seed_data.mjs
 *
 * The generated JSON is committed so the Flutter app never needs a network call
 * to display Quran text, and no LLM is ever asked to produce Quranic content.
 */
import { writeFile, mkdir } from 'node:fs/promises';
import { execFileSync } from 'node:child_process';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const base = 'https://api.alquran.cloud/v1';
const curl = process.platform === 'win32' ? 'curl.exe' : 'curl';

// curl is used instead of fetch() because some Windows networks time out on IPv6.
function getJson(path) {
  const output = execFileSync(curl, ['-sSL', '--max-time', '90', `${base}${path}`], {
    encoding: 'utf8',
    maxBuffer: 32 * 1024 * 1024,
  });
  const json = JSON.parse(output);
  if (json.code !== 200 || !json.data) throw new Error(`${path}: ${JSON.stringify(json)}`);
  return json.data;
}

function cleanText(text) {
  return String(text ?? '').replace(/\s+/gu, ' ').trim();
}

async function main() {
  const [surahs, arabic, translation, transliteration] = await Promise.all([
    getJson('/surah'),
    getJson('/quran/quran-uthmani'),
    getJson('/quran/en.sahih'),
    getJson('/quran/en.transliteration'),
  ]);

  const translationByNumber = new Map();
  for (const surah of translation.surahs) {
    for (const ayah of surah.ayahs) translationByNumber.set(ayah.number, cleanText(ayah.text));
  }
  const transliterationByNumber = new Map();
  for (const surah of transliteration.surahs) {
    for (const ayah of surah.ayahs) transliterationByNumber.set(ayah.number, cleanText(ayah.text));
  }

  const verses = [];
  const juzBySurah = new Map();
  for (const surah of arabic.surahs) {
    const juzValues = surah.ayahs.map((ayah) => ayah.juz);
    juzBySurah.set(surah.number, { start: Math.min(...juzValues), end: Math.max(...juzValues) });
    for (const ayah of surah.ayahs) {
      verses.push({
        globalNumber: ayah.number,
        surahNumber: surah.number,
        numberInSurah: ayah.numberInSurah,
        arabic: cleanText(ayah.text),
        translation: translationByNumber.get(ayah.number) ?? '',
        transliteration: transliterationByNumber.get(ayah.number) ?? '',
        juz: ayah.juz,
        page: ayah.page,
        hizbQuarter: ayah.hizbQuarter,
        sajda: Boolean(ayah.sajda),
        // Verified reciter audio from the AlQuran Cloud audio CDN.
        audioUrl: `https://cdn.islamic.network/quran/audio/128/ar.alafasy/${ayah.number}.mp3`,
      });
    }
  }

  const metadata = surahs.map((surah) => {
    const juz = juzBySurah.get(surah.number) ?? { start: 1, end: 1 };
    return {
      number: surah.number,
      arabicName: surah.name,
      englishName: surah.englishName,
      englishNameTranslation: surah.englishNameTranslation,
      revelationType: surah.revelationType,
      numberOfAyahs: surah.numberOfAyahs,
      juzStart: juz.start,
      juzEnd: juz.end,
    };
  });

  const sampleRefs = ['1:1', '2:255', '55:1', '112:1', '113:1', '114:1'];
  const annotated = await Promise.all(sampleRefs.map((ref) => getJson(`/ayah/${ref}/quran-tajweed`)));
  const samples = annotated.map((ayah) => ({
    ref: `${ayah.surah.number}:${ayah.numberInSurah}`,
    surahNumber: ayah.surah.number,
    numberInSurah: ayah.numberInSurah,
    globalNumber: ayah.number,
    annotatedText: cleanText(ayah.text),
  }));

  const dataset = {
    source: {
      provider: 'AlQuran Cloud (Islamic Network)',
      api: 'https://alquran.cloud/api',
      retrievedAt: new Date().toISOString(),
      arabicEdition: 'quran-uthmani (Tanzil / Quran Academy Uthmani text)',
      translationEdition: 'en.sahih (Saheeh International)',
      transliterationEdition: 'en.transliteration',
      tajweedEdition: 'quran-tajweed',
      audioEdition: 'ar.alafasy (Mishary Rashid Alafasy)',
      audioCdn: 'https://cdn.islamic.network/quran/audio/128/ar.alafasy/{globalAyahNumber}.mp3',
    },
    surahs: metadata,
    verses,
  };

  for (const file of ['assets/quran', 'assets/seed']) {
    await mkdir(resolve(root, file), { recursive: true });
  }
  await writeFile(resolve(root, 'assets/quran/quran_dataset.json'), JSON.stringify(dataset));
  await writeFile(
    resolve(root, 'assets/quran/tajweed_samples.json'),
    JSON.stringify({ source: dataset.source, samples }),
  );
  console.log(`Wrote ${metadata.length} surahs, ${verses.length} verses and ${samples.length} Tajweed samples.`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
