# Lista e shitësit — çfarë bën ti, dhe kur

Paketa për blerësin është te `paketa-shitje/` (në anglisht). Ky dokument është vetëm për ty
dhe **nuk** i jepet blerësit.

## Para se ta listosh

1. **Faqja duhet të punojë kur blerësi e kontrollon.** Abonimi i API-Football
   ka skaduar. Rinovoje për periudhën e shitjes, ose thuaje hapur në listim
   ("e pezulluar") dhe prit çmim më të ulët.
2. **Skema e saktë e databazës.** Ekzekuto `paketa-shitje/db/eksporto_skemen_reale.sql` në
   Supabase-in tënd dhe më dërgo CSV-në. `paketa-shitje/db/schema.sql` është rindërtuar nga
   kodi dhe është provuar, por me eksportin bëhet identike me tënden.
3. **Numrat e listimit.** Ekzekuto `paketa-shitje/db/track_record.sql`. Rreshti `TOTAL`
   zëvendëson numrat e shtatorit te `paketa-shitje/LISTING.md`.
4. **Imazhet e faqes.** Te repo është vetëm `index.html`. Imazhet, ikonat,
   `og-image.jpg` etj. janë vetëm te Netlify: Netlify → Deploys → deploy-i i
   fundit → **Download**. Vendosi te `paketa-shitje/frontend/`, ose m'i dërgo.
5. **Plotëso fushat [SELLER]** te `paketa-shitje/HANDOVER.md` dhe `paketa-shitje/LISTING.md`: ku është
   email-i zyrtar, emrat e rrjeteve sociale, Whop, kostot mujore, trafiku,
   të ardhurat dhe arsyeja e shitjes.
6. **Provat:** pamje ekrani nga Whop/NOWPayments (të ardhurat), Google
   Analytics/Search Console (trafiku), numri i përdoruesve.
7. **Vendos për përdoruesit:** a i kalojnë blerësit apo jo. Nëse po, duhet
   të shkruhet në kontratë dhe përdoruesit duhen njoftuar.

## Gjatë shitjes

- **Pagesa vetëm me escrow.** Asgjë nuk dorëzohet para se paratë të jenë aty.
- **Migrimin e bën TI**, me `paketa-shitje/scripts/migrate_data.py`. Blerësi të jep një
  çelës të përkohshëm të projektit të **tij**, pastaj e ndërron.
- **Mos ia jep kurrë blerësit çelësin `service_role` të projektit tënd.** Ai
  çelës hap çdo tabelë, edhe financat (`fin_*`).
- **Mos e transfero repon aktuale.** Historiku i saj ka financat dhe çelësin
  e vjetër `anon`. Blerësi merr vetëm këtë dosje, si repo e re.
- **Domaini transferohet i fundit.**

## Pas shitjes

- **Ndalo cron-et e tua** në cron-job.org. Përndryshe serveri yt vazhdon të
  gjenerojë parashikime dhe të harxhojë kërkesa.
- **Financat vazhdojnë të punojnë** te adresa e Render-it tënd
  (`soccer1x2-api.onrender.com/financat`), sepse nuk varen nga domaini.
  Mos e fshi shërbimin e Render-it as projektin Supabase. Më vonë i ndajmë
  financat në një shërbim më vete.
- **Fshi ose ndërro** çelësat e tu: OAuth client i Google-it, forma e
  Formspree-së, sekretet e Render-it (pasi blerësi ka vendosur të vetat).
- **Hiq email-in dhe numrin tënd** nga çdo llogari që i kalove blerësit.
