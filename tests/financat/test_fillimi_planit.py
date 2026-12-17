"""Plani qe nis me vone: "qeraja e radhes eshte me 20 janar".

Me pare 'e lira' dhe 'levizja e radhes' e shihnin vetem diten e pageses dhe
e injoronin daten e fillimit, ndaj qeraja e dhjetorit dilte ende si detyrim.
"""
import sys
from datetime import date as _date
sys.path.insert(0, str(__import__("pathlib").Path(__file__).resolve().parents[2]))
from baza_prove import Baza
import financat
from fastapi import FastAPI
from fastapi.testclient import TestClient


class DataFikse(_date):
    @classmethod
    def today(cls):
        return cls(2026, 12, 17)


financat.date = DataFikse
baza = Baza(); financat._sb = baza.sb; financat.PROBLEMET.clear()
app = FastAPI(); app.include_router(financat.router)
kl = TestClient(app); K = {"X-Fin-Token": "token-prove"}

ok = keq = 0
def po(k_, emri, detaj=""):
    global ok, keq
    if k_: ok += 1; print(f"  ✓ {emri}")
    else: keq += 1; print(f"  ✗ {emri} — {detaj}")

def API(rruga, trupi=None, metoda="POST"):
    r = kl.request(metoda, "/api/fin" + rruga, headers=K, json=trupi)
    if r.status_code != 200:
        raise AssertionError(f"{rruga} → {r.status_code}: {r.text[:300]}")
    return r.json()

baza.te_dhenat["fin_cilesimet"] = [
    {"celes": "monedha_baze", "vlera": "ALL"},
    {"celes": "kurset", "vlera": {"ALL": 1.0, "EUR": 98.0}},
    {"celes": "zona_kohore", "vlera": "Europe/Tirane"},
]
banka = API("/te-dhena/llogarite", {"emri": "Banka", "lloji": "bank",
            "monedha": "ALL", "bilanci_fillestar": 300000})
# Rroga me 5 te muajit: horizonti i 'te lires' shkon deri me 5 janar.
API("/te-dhena/te-ardhurat", {"emri": "Rroga", "lloji": "page",
    "shuma_mujore": 90000, "monedha": "ALL", "dita_pageses": 5,
    "llogaria_id": banka["id"], "siguria": 5})
qeraja = API("/te-dhena/planet", {"emri": "Qeraja", "drejtimi": "dalje",
    "shuma": 40000, "monedha": "ALL", "frekuenca": "mujore",
    "dita_pageses": 20, "data_fillimit": "2026-01-01", "probabiliteti": 100,
    "horizonti": "urgjent", "kategoria": "qeraja"})

def planet_e_lires(p):
    return [x["emri"] for x in p["e_lira"]["lista"]["planet"]]

print("\n1. PARA NDRYSHIMIT: QERAJA E 20 DHJETORIT ZE PARA")
p = API("/panel", metoda="GET")
po("Qeraja" in planet_e_lires(p), "qeraja numerohet te 'e lira'",
   planet_e_lires(p))
lr = p["levizja_e_radhes"] or {}
po(lr.get("emri") == "Qeraja" and lr.get("data") == "2026-12-20",
   "levizja e radhes: qeraja me 20 dhjetor", lr)
e_lira_para = p["e_lira"]["e_lira"]

print("\n2. QERAJA E RADHES ESHTE ME 20 JANAR, 50.000")
API(f"/te-dhena/planet/{qeraja['id']}", {"shuma": 50000,
    "data_fillimit": "2027-01-20"}, metoda="PATCH")
p = API("/panel", metoda="GET")
po("Qeraja" not in planet_e_lires(p), "qeraja e dhjetorit s'ze me para",
   planet_e_lires(p))
po(abs(p["e_lira"]["e_lira"] - (e_lira_para + 40000)) < 1,
   "'e lira' u rrit me 40.000", (e_lira_para, p["e_lira"]["e_lira"]))
lr = p["levizja_e_radhes"] or {}
po(not (lr.get("emri") == "Qeraja" and lr.get("data", "") < "2027-01-20"),
   "levizja e radhes nuk e tregon qerane para 20 janarit", lr)
nj = [n for n in API("/njoftimet", metoda="GET").get("njoftimet", [])
      if n.get("emri") == "Qeraja"]
po(all(n.get("data_pritur", "") >= "2027-01-20" for n in nj),
   "asnje njoftim per qerane e dhjetorit", nj)

print("\n3. FUNKSIONI NDIHMES")
po(financat._dita_e_pare_pas(20, DataFikse(2027, 1, 20)) == DataFikse(2027, 1, 20),
   "dita 20 nga 20 janari = 20 janar")
po(financat._dita_e_pare_pas(5, DataFikse(2027, 1, 20)) == DataFikse(2027, 2, 5),
   "dita 5 nga 20 janari = 5 shkurt")
po(not financat._plani_vlen_me({"data_mbarimit": "2026-12-01"},
                               DataFikse(2026, 12, 20)),
   "plan i mbaruar nuk vlen me")

print(f"\nOK: {ok}  DESHTIME: {keq}")
sys.exit(1 if keq else 0)
