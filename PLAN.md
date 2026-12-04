# Swap · plan za demo aplikaciju

Datum: 4.12.2026. Cilj: klikabilan demo na iPhone simulatoru koji izgleda i ponaša se kao prava aplikacija, za finale InnovNation-a i za razgovore sa korisnicima.

Izvori: `Mocks/` (8 tabli iz GPT-a), `~/Desktop/Investicije/untitled folder/swap-dokumentacija/` (opis, funkcionalnosti, vizuelni identitet).

## Odluke

| Pitanje | Odluka | Zašto |
|---|---|---|
| Tehnologija | **SwiftUI**, iOS 26, bez spoljnih biblioteka | Traženo „u Swiftu, u Xcode-u”. Najbrži put do Apple osećaja (staklena traka, sistemski serif, haptika) |
| Projekat | `SwapApp/SwapApp.xcodeproj`, kod u `SwapApp/App/` | Fajlovi se sami pojavljuju u Xcode-u (sinhronizovani folder) |
| Podaci | Sve lokalno, izmišljeni sadržaj u kodu | Demo bez servera, kao demo režim u JaeWalk-u |
| „Video” | Animirane scene nacrtane u SwiftUI (veliki brojevi, grafikoni, marker) | Nema video fajlova, a izgleda kao naši šabloni. Pravi MP4 se ubacuje kasnije |
| Zvuk | Simuliran napredak sa titlom reč po reč | Bez glasa u prvoj verziji dema |
| Fontovi | New York (sistemski serif), SF Pro, Noteworthy za beleške | Sve je već na iPhone-u, ništa se ne preuzima |
| Lik Mark | Prvo vektorski u SwiftUI, zatim slike sa kie.ai | Demo radi odmah, slike se zamene kad stignu |
| Naplata | Lažna: ekran ponude, „kupovina” bez StoreKit-a | Demo ne sme da naplaćuje |
| Brend | Boje, fontovi i tekstovi na jednom mestu (`Brand/`) | Kao `brand/` u JaeWalk-u |

## Faze (svaka se vidi u simulatoru kad se završi)

| # | Faza | Ekrani iz mockova | Gotovo je kad |
|---|---|---|---|
| 0 | Kostur | — | Aplikacija se pokreće, brend (boje, fontovi, marker, dugme, staklena traka sa 3 stavke) |
| 1 | Onboarding | Welcome, Goal, Topics, Scroll time, Gestures | Prolazi se do niza, izbor tema se pamti |
| 2 | Niz | Feed, swipe up/down/right/left, Paused | Uspravno listanje, desno = dublje u knjigu, levo = list sa formatima, dodir = pauza |
| 3 | Formati i kraj ideje | Listen, Read, Try it today, Idea complete, Save | Promena formata nastavlja istu ideju, posle ideje ide radnja |
| 4 | Pamćenje i Today | Recall day 1/3/7, Kept, Your reviews, Check-in, Your week | Pitanje na jedan dodir, tačan odgovor dobija marker, „Kept” posle 7. dana |
| 5 | Biblioteka | Library, Topic, Book, Series, Save sheet | Tema → knjiga → ideja otvara niz |
| 6 | Profil i naplata | You, Topics, Notifications, Appearance, Account, Offer, Subscription | Promena teme Paper/Ink radi, otkaz pretplate u jedan dodir |
| 7 | Materijali sa kie.ai | Mark u 8 poza, ikona aplikacije | Jedna generacija = tabla sa više poza, isečena na pojedinačne slike |
| 8 | Dorada | sve | Prolaz kroz ceo tok na simulatoru, ispravke, snimci ekrana |

## Demo prečice

Za prezentaciju: dug pritisak na „Today” otvara meni za demo (preskoči dan, pokaži pitanje za dan 7, vrati onboarding). Tako se ceo tok pokaže za 2 minuta.

## Sadržaj dema

6 tema, 5 knjiga, 14 ideja. Svaka ideja ima: naslov, scenu za „video”, tekst za čitanje, rečenicu za titl, radnju „Try it today” i pitanje sa tri odgovora. Ideje su prepričane našim rečima, bez citata.

## kie.ai (racionalno)

- Jedna generacija = jedna tabla sa više elemenata na ravnoj pozadini boje papira `#F7F6F1`, zatim isecanje skriptom.
- Generacija 1: Mark u 8 poza (hello, this way, got it, hmm, no surprises, tonight, best week, resting).
- Generacija 2: ikona aplikacije (svetla i tamna) + 2 dodatne poze ako zatrebaju.
- Ukupno 2 do 3 generacije za ceo demo.

## Van dema (kasnije)

Pravi video i glas, server (Supabase), StoreKit i RevenueCat, obaveštenja, Screen Time, analitika.
