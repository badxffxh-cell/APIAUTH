"""Elenco original do MOLAS (além do Maestro): Tamborim, Dona Cabrita, Dentuço e o traje Cão de Cobre.

Cada personagem tem: *_mats(lp, worn), *_corpo(lp, R, worn, M), *_cabeca(lp, R, worn, M, jaw), *_mandibula(lp, R, worn, M).
Pontos do corpo em data/rigs/<id>.json (mesmo arquivo que o Godot lê). Frente para -Y, metros.
receita_personagem(lp, id, parte) monta as 7 partes usadas no jogo (montado, desgastado, endo, pele, máscara, mandíbulas).
"""
from __future__ import annotations

import math
import random

import bpy

import molas_kit as mk
from molas_kit import V, arc_points, blob, cut, disc, helix, jagged_ring, limb, ring_points


def _m(lp, nome, cor, r=.8, **k):
    return lp.material(nome, cor, r, **k)


def _desbota(cor: str, k=.68, cinza=.18) -> str:
    c = [int(cor.lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)]
    g = sum(c) / 3
    c = [int((v * (1 - cinza) + g * cinza) * k) for v in c]
    return "#%02x%02x%02x" % tuple(c)


def _paleta(lp, base: dict, worn: bool) -> dict:
    M = {}
    for nome, (cor, rough) in base.items():
        M[nome] = _m(lp, nome, _desbota(cor) if worn and nome not in ("aco", "buraco") else cor, rough)
    M["aco"] = _m(lp, "aco", "#8d9299", .45, metallic=.3)
    M["brilho"] = lp.material("brilho", "#fff4d6", .3, emission="#fff0c8", emission_strength=2.0)
    return M


def _mao_garra(lp, nome, mao, cotovelo, mat, unha=None, n=4, comp=.09, r=.022):
    d = (V(mao) - V(cotovelo)).normalized()
    lado = d.cross(V((0, 0, 1)))
    if lado.length < 1e-3:
        lado = V((1, 0, 0))
    lado.normalize()
    out = [blob(lp, f"{nome}_palma", mao, (.055, .055, .05), mat, subdiv=1)]
    for k in range(n):
        off = lado * ((k - (n - 1) / 2) * .03)
        b = V(mao) + d * .03 + off
        tip = b + d * comp + off * .6 + V((0, 0, -.02))
        out.append(limb(lp, f"{nome}_dedo{k}", b, tip, r, r * .6, verts=5, mat=mat))
        if unha is not None:
            out.append(limb(lp, f"{nome}_unha{k}", tip, tip + d * .03, r * .6, 0, verts=4, mat=unha))
    return out


def _perna(lp, nome, R, side, coxa_mat, canela_mat, pe_mat, r0=.13, r1=.1, r2=.07, pe=(.09, .15, .06), garras=None):
    hp, kn, an = R[f"quadril_{side}"], R[f"joelho_{side}"], R[f"tornozelo_{side}"]
    out = [limb(lp, f"{nome}_coxa_{side}", hp, kn, r0, r1, verts=8, mat=coxa_mat),
           limb(lp, f"{nome}_canela_{side}", kn, an, r1 * .85, r2, verts=8, mat=canela_mat),
           blob(lp, f"{nome}_joelho_{side}", kn, (r1, r1, r1 * .9), coxa_mat, subdiv=1),
           blob(lp, f"{nome}_pe_{side}", (an[0], an[1] - pe[1] * .45, pe[2] * .8), pe, pe_mat, subdiv=2)]
    if garras is not None:
        for k, dx in enumerate((-.045, 0, .045)):
            b = V((an[0] + dx, an[1] - pe[1] * 1.25, .04))
            out.append(limb(lp, f"{nome}_garra_{side}{k}", b, b + V((dx * .3, -.05, -.02)), .02, 0, verts=4, mat=garras))
    return out


def _braco(lp, nome, R, side, manga_mat, ante_mat, r0=.09, r1=.075, r2=.06, ombreira=True):
    sh, el, ha = R[f"ombro_{side}"], R[f"cotovelo_{side}"], R[f"mao_{side}"]
    out = [limb(lp, f"{nome}_braco_{side}", sh, el, r0, r1, verts=8, mat=manga_mat),
           blob(lp, f"{nome}_cotovelo_{side}", el, (r1, r1, r1), manga_mat, subdiv=1),
           limb(lp, f"{nome}_antebraco_{side}", el, ha, r1 * .95, r2, verts=8, mat=ante_mat)]
    if ombreira:
        out.append(blob(lp, f"{nome}_ombro_{side}", sh, (r0 * 1.25, r0 * 1.2, r0 * 1.1), manga_mat, subdiv=2))
    return out


def _remover(objs, nomes):
    """Tira peças da lista E da cena (senão elas ainda fariam sombra na AO assada)."""
    out = []
    for x in objs:
        if x.name in nomes:
            bpy.data.objects.remove(x, do_unlink=True)
        else:
            out.append(x)
    bpy.context.view_layer.update()
    return out


def _rasgo_antebraco(lp, nome, R, side, pele_mat, aco, fio):
    el, ha = V(R[f"cotovelo_{side}"]), V(R[f"mao_{side}"])
    return [jagged_ring(lp, f"{nome}_rasgo", el + (ha - el) * .2, ha - el, .075, .06, pele_mat, teeth=8, amp=.35, seed=17),
            limb(lp, f"{nome}_osso", el, ha, .03, .026, verts=6, mat=aco),
            lp.tube(f"{nome}_fio", [el + V((.03, -.03, 0)), (el + ha) / 2 + V((.05, -.05, .02)), ha + V((.02, -.02, .03))],
                    radius=.009, sides=4, mat=fio)]


def _buraco_peito(lp, objs, nomes, centro, raio, mat_buraco, aco, fio, seed=31):
    hole = blob(lp, "buraco", centro, (raio, raio * 1.05, raio * 1.05), mat_buraco, subdiv=2, jit=.25, seed=seed)
    for nm in nomes:
        o = next((x for x in objs if x.name == nm), None)
        if o is not None:
            objs[objs.index(o)] = cut(lp, o, lp.duplicate(hole, f"cut_{nm}"))
    bpy.data.objects.remove(hole, do_unlink=True)
    cx, cy, cz = centro
    for k, dz in enumerate((-.06, 0, .06)):
        objs.append(lp.tube(f"costela{k}", [(cx - raio * .9, cy + .1, cz + dz), (cx, cy + .03, cz + dz + .01), (cx + raio * .9, cy + .08, cz + dz)],
                            radius=.013, sides=4, mat=aco))
    objs.append(lp.tube("fio_peito", [(cx - .06, cy + .1, cz - .08), (cx + .02, cy + .02, cz), (cx + .08, cy + .08, cz + .1)],
                        radius=.009, sides=4, mat=fio))


# ============================================================================== endoesqueleto genérico
def build_endo(lp, R, extra_molas=False):
    """Endoesqueleto guiado pelo rig: pelve, pernas, coluna, costelas, braços, gaiola da cabeça, olhos, focinho."""
    aco = lp.material("aco", "#a2a7ae", 0.4, metallic=0.35)
    aco_esc = lp.material("aco_escuro", "#5d6168", 0.5, metallic=0.3)
    latao = lp.material("latao", "#c29a45", 0.35, metallic=0.45)
    fio = lp.material("fio", "#9b2f24", 0.6)
    olho = lp.material("olho_endo", "#ddd4bf", 0.4)
    pupila = lp.material("pupila_endo", "#28252a", 0.5)
    o = []
    hip, neck, C = V(R["quadril"]), V(R["pescoco"]), V(R["cabeca"])
    larg = abs(R["ombro_l"][0])
    rc = R["cabeca_raio"]
    pel = lp.box("pelve", size=(larg * 1.25, .2, .13), loc=hip, mat=aco_esc, bevel_width=.015)
    lp.taper(pel, .8, "z")
    o.append(pel)
    for side in ("l", "r"):
        hp, kn, an = V(R[f"quadril_{side}"]), V(R[f"joelho_{side}"]), V(R[f"tornozelo_{side}"])
        o.append(disc(lp, f"jq_{side}", hp, (1, 0, 0), .055, .07, verts=10, mat=latao))
        o.append(limb(lp, f"femur_{side}", hp, kn, .045, .038, verts=6, mat=aco))
        o.append(disc(lp, f"jj_{side}", kn, (1, 0, 0), .045, .06, verts=10, mat=latao))
        o.append(limb(lp, f"tibia_{side}", kn, an, .038, .032, verts=6, mat=aco))
        o.append(disc(lp, f"jt_{side}", an, (1, 0, 0), .035, .05, verts=8, mat=latao))
        o.append(lp.box(f"pe_{side}", size=(.13, .22, .035), loc=(an.x, an.y - .05, .018), mat=aco_esc, bevel_width=.008))
        off = V((0, -.06, 0))
        o.append(limb(lp, f"pistao_coxa_{side}", hp + off + V((0, 0, -.05)), (hp + kn) / 2 + off, .028, .028, verts=8, mat=aco_esc))
        o.append(limb(lp, f"haste_coxa_{side}", (hp + kn) / 2 + off, kn + off + V((0, 0, .04)), .014, .014, verts=6, mat=aco))
    o.append(limb(lp, "coluna", hip + V((0, .04, .05)), neck + V((0, 0, -.02)), .03, .026, verts=6, mat=aco_esc))
    alt = neck.z - hip.z
    for k in range(5):
        o.append(disc(lp, f"vertebra{k}", (0, .04, hip.z + alt * (.15 + k * .17)), (0, 0, 1), .046, .03, verts=8, mat=latao))
    for k, (t, rx) in enumerate(((.36, .8), (.55, .86), (.74, .76))):
        o.append(lp.tube(f"costela{k}", ring_points((0, .02, hip.z + alt * t), larg * rx, .19, n=12), radius=.016, sides=4,
                         mat=aco, closed=True))
    o.append(limb(lp, "esterno", (0, -.17, hip.z + alt * .27), (0, -.16, hip.z + alt * .78), .016, .016, verts=6, mat=aco))
    o.append(lp.box("caixa_forca", size=(.26, .11, alt * .36), loc=(0, .17, hip.z + alt * .5), mat=aco_esc, bevel_width=.012))
    o.append(lp.box("etiqueta_caixa", size=(.14, .01, .07), loc=(0, .228, hip.z + alt * .56), mat=latao, bevel_width=.003))
    o.append(limb(lp, "clavicula", R["ombro_l"], R["ombro_r"], .03, .03, verts=6, mat=aco_esc))
    for side in ("l", "r"):
        sh, el, ha = V(R[f"ombro_{side}"]), V(R[f"cotovelo_{side}"]), V(R[f"mao_{side}"])
        o.append(disc(lp, f"jo_{side}", sh, (1, 0, 0), .055, .07, verts=10, mat=latao))
        o.append(limb(lp, f"umero_{side}", sh, el, .04, .035, verts=6, mat=aco))
        o.append(disc(lp, f"jc_{side}", el, (1, 0, 0), .04, .055, verts=8, mat=latao))
        o.append(limb(lp, f"radio_{side}", el, ha, .034, .028, verts=6, mat=aco))
        d = (ha - el).normalized()
        for k, off in enumerate(((-.03, 0, 0), (.0, -.03, 0), (.03, 0, 0))):
            b = ha + V(off) * .6
            o.append(limb(lp, f"dedo_{side}{k}", b, b + d * .1 + V(off) * .8, .011, .006, verts=5, mat=aco))
        o.append(lp.tube(f"fio_braco_{side}", [sh + V((0, -.03, -.03)), (sh + el) / 2 + V((0, -.04, 0)), el + V((0, -.03, .02)),
                                               (el + ha) / 2 + V((0, -.035, 0))], radius=.008, sides=4, mat=fio))
    o.append(limb(lp, "pescoco", neck, C + V((0, .02, -rc * .5)), .034, .03, verts=6, mat=aco_esc))
    o.append(disc(lp, "base_cranio", C + V((0, 0, -rc * .52)), (0, 0, 1), rc * .75, .035, verts=10, mat=aco_esc, r_front=rc * .65))
    o.append(lp.tube("aro_cabeca", ring_points(C + V((0, 0, -.02)), rc, rc * .88, n=12), radius=.012, sides=4, mat=aco, closed=True))
    o.append(lp.tube("arco_cabeca", arc_points(C + V((0, .02, -.02)), rc * .96, 0, 180, n=8, plane="XZ"), radius=.012, sides=4, mat=aco))
    o.append(lp.tube("arco_cabeca2", arc_points(C + V((0, 0, -.02)), rc * .9, 20, 160, n=6, plane="YZ"), radius=.012, sides=4, mat=aco))
    olhos = R.get("olhos") or [list(C + V((-.115, -.2, .02))), list(C + V((.115, -.2, .02)))]
    for k, ec in enumerate(olhos):
        ec = V(ec) + V((0, .03, 0))
        o.append(disc(lp, f"soquete_{k}", ec + V((0, .03, 0)), (0, -1, 0), .065, .05, verts=10, mat=aco_esc))
        o.append(blob(lp, f"olho_{k}", ec + V((0, -.02, 0)), (.055, .045, .055), olho, subdiv=2))
        o.append(blob(lp, f"pupila_{k}", ec + V((0, -.062, 0)), (.024, .012, .024), pupila, subdiv=1))
    if "focinho" in R:
        f = V(R["focinho"])
        o.append(limb(lp, "focinho_sup", C + V((0, -rc * .6, -.02)), f + V((0, .03, .02)), .045, .025, verts=4, mat=aco_esc))
        h = V(R["bico_charneira"])
        o.append(limb(lp, "mandibula_chapa", h, f + V((0, .06, -.07)), .035, .02, verts=4, mat=aco_esc))
        o.append(disc(lp, "charneira", h, (1, 0, 0), .03, .12, verts=8, mat=latao))
    o.append(lp.tube("fio_coluna", [hip + V((.05, .1, .05)), (hip + neck) / 2 + V((.07, .12, 0)), neck + V((.04, .09, 0)),
                                    C + V((.05, .12, -.1))], radius=.011, sides=4, mat=fio))
    if extra_molas:
        for k, p in enumerate(R.get("molas", {}).values()):
            p = V(p)
            o.append(helix(lp, f"mola_extra{k}", (p.x, p.y, p.z - .06), .028, .12, 5, .005, pts_per_turn=10, sides=4, mat=aco))
            o.append(lp.box(f"placa_mola{k}", (.07, .05, .012), (p.x, p.y, p.z - .066), mat=latao, bevel_width=.002))
    return o


# ============================================================================== TAMBORIM (guaxinim baterista)
def tamborim_mats(lp, worn=False):
    return _paleta(lp, {"pelo": ("#8d8a84", .9), "pelo_esc": ("#45434a", .9), "creme": ("#e6ddc8", .85),
                        "casaca": ("#2f4f7a", .7), "dourado": ("#d1a640", .45), "vermelho": ("#a8322c", .6),
                        "carvao": ("#26242a", .6)}, worn)


def tamborim_corpo(lp, R, worn=False, M=None):
    M = M or tamborim_mats(lp, worn)
    o = []
    t = lp.lathe("tronco", [(0, .62), (.2, .64), (.28, .74), (.3, .9), (.29, 1.08), (.26, 1.22), (.2, 1.36), (.12, 1.44), (0, 1.47)],
                 segments=12, mat=M["pelo"])
    t.scale = (1, .85, 1)
    t.location = (0, .02, 0)
    o.append(t)
    o.append(blob(lp, "barriga", (0, -.17, .96), (.18, .1, .24), M["creme"], jit=.02, seed=4))
    jaq = lp.lathe("casaca", [(.29, .96), (.31, 1.08), (.29, 1.22), (.23, 1.36), (.15, 1.44), (0, 1.45)], segments=12, mat=M["casaca"])
    jaq.scale = (1, .88, 1)
    jaq.location = (0, .025, 0)
    cortador = lp.box("corte", (.22, .4, .6), (0, -.3, 1.15), mat=M["carvao"])
    lp.taper(cortador, .5, "z")
    o.append(cut(lp, jaq, cortador))
    for k, z in enumerate((1.12, 1.22, 1.32)):
        for s in (-1, 1):
            o.append(limb(lp, f"alamar{k}{s}", (s * .07, -.24 + .02 * k, z), (s * .17, -.21 + .02 * k, z), .012, .012, verts=4, mat=M["dourado"]))
    o.append(lp.lathe("gola", [(.12, 1.42), (.17, 1.43), (.15, 1.5), (.1, 1.5)], segments=10, mat=M["casaca"]))
    for s, side in ((-1, "l"), (1, "r")):
        sh = V(R[f"ombro_{side}"])
        o.append(disc(lp, f"dragona_{side}", sh + V((0, 0, .07)), (0, 0, 1), .09, .025, verts=10, mat=M["dourado"]))
        for k in range(4):
            a = math.radians(-60 + k * 40)
            p = sh + V((s * .08 * math.cos(a) * .9, .08 * math.sin(a), .06))
            o.append(limb(lp, f"franja_{side}{k}", p, p + V((s * .01, 0, -.07)), .009, .006, verts=4, mat=M["dourado"]))
        o += _braco(lp, "t", R, side, M["casaca"], M["pelo"], .085, .07, .055)
        o += _mao_garra(lp, f"mao_{side}", R[f"mao_{side}"], R[f"cotovelo_{side}"], M["carvao"], n=4, comp=.06, r=.018)
    # baquetas presas nas mãos (uma quebrada na versão gasta)
    for s, side in ((-1, "l"), (1, "r")):
        ha = V(R[f"mao_{side}"])
        ponta = V((s * .07, -.5, .95)) if not (worn and side == "l") else ha + (V((s * .07, -.5, .95)) - ha) * .45
        o.append(limb(lp, f"baqueta_{side}", ha + V((s * .04, .09, .07)), ponta, .012, .009, verts=6, mat=M["creme"]))
        o.append(blob(lp, f"ponta_baqueta_{side}", ponta, (.016, .016, .016), M["carvao"], subdiv=1))
    # caixa (tarol) na cintura com talabarte
    drum = lp.lathe("tarol", [(0, -.075), (.2, -.075), (.2, .075), (0, .075)], segments=12, mat=M["vermelho"])
    drum.rotation_euler = (math.radians(-14), 0, 0)
    drum.location = (0, -.4, .84)
    o.append(drum)
    pele_tarol = disc(lp, "pele_tarol", (0, -.418, .918), (0, -.24, .97), .19, .012, verts=12, mat=M["creme"])
    o.append(pele_tarol)
    if worn:
        o.append(disc(lp, "rasgo_tarol", (.05, -.425, .928), (0, -.24, .97), .08, .012, verts=7, mat=M["carvao"]))
    for k in range(6):
        a = 2 * math.pi * k / 6
        p = V((.205 * math.cos(a), -.4 + .205 * math.sin(a) * .97, .84 + .205 * math.sin(a) * .24))
        o.append(limb(lp, f"tensor{k}", p + V((0, .02, -.07)), p + V((0, -.02, .07)), .008, .008, verts=4, mat=M["dourado"]))
    o.append(lp.tube("talabarte", [(-.26, -.12, 1.34), (-.12, -.28, 1.15), (.08, -.34, .96), (.18, -.36, .9)], radius=.018, sides=4, mat=M["creme"]))
    for side in ("l", "r"):
        o += _perna(lp, "t", R, side, M["pelo"], M["pelo_esc"], M["carvao"], .12, .09, .06, (.08, .13, .05))
    if worn:
        o = _remover(o, ("t_canela_r",))
        o.append(limb(lp, "canela_aco", R["joelho_r"], R["tornozelo_r"], .035, .03, verts=6, mat=M["aco"]))
        o.append(jagged_ring(lp, "rasgo_perna", V(R["joelho_r"]) + V((0, 0, -.05)), (0, 0, -1), .08, .05, M["pelo_esc"], amp=.4, seed=21))
    # cauda listrada
    pts = [(0, .3, .72), (0, .45, .74), (0, .58, .86), (0, .64, 1.02), (0, .62, 1.18), (0, .55, 1.3)]
    n = len(pts) - (2 if worn else 0)
    for k in range(n - 1):
        r0, r1 = .11 - k * .01, .11 - (k + 1) * .01
        o.append(limb(lp, f"cauda{k}", pts[k], pts[k + 1], r0, r1, verts=10, mat=M["pelo_esc"] if k % 2 else M["pelo"]))
        o.append(blob(lp, f"no_cauda{k}", pts[k + 1], (r1, r1, r1), M["pelo_esc"] if k % 2 else M["pelo"], subdiv=1))
    if worn:
        o.append(jagged_ring(lp, "cauda_rasgo", pts[n - 1], (0, .3, 1), .09, .04, M["pelo"], amp=.4, seed=66))
        _buraco_peito(lp, o, ("tronco", "barriga"), (.08, -.25, .92), .1, M["carvao"], M["aco"], M["vermelho"])
    return o


def tamborim_cabeca(lp, R, worn=False, M=None, jaw=True):
    M = M or tamborim_mats(lp, worn)
    C = V(R["cabeca"])
    o = [blob(lp, "cranio", C, (.27, .24, .23), M["pelo"], jit=.02, seed=71),
         blob(lp, "mascara", C + V((0, -.17, .045)), (.25, .07, .075), M["pelo_esc"], subdiv=2)]
    for s in (-1, 1):
        o.append(lp.extrude_profile(f"bochecha{s}", [(0, .05), (.1, .0), (.16, -.06), (.1, -.07), (.12, -.13), (.03, -.1), (0, -.08)],
                                    depth=.07, loc=C + V((s * .17, -.12, -.06)), rot=(0, 0, s * 20), mat=M["creme"]))
        o.append(lp.extrude_profile(f"orelha{s}", [(-.08, 0), (.08, 0), (.0, .17)], depth=.04,
                                    loc=C + V((s * .16, .02, .17)), rot=(0, s * -25, 0), mat=M["pelo_esc"]))
        o.append(lp.extrude_profile(f"orelha_in{s}", [(-.05, .02), (.05, .02), (.0, .12)], depth=.02,
                                    loc=C + V((s * .16, -.01, .17)), rot=(0, s * -25, 0), mat=M["creme"]))
    for k, ec in enumerate(R["olhos"]):
        ec = V(ec) + V((0, -.035, 0))
        if worn and k == 0:
            o.append(blob(lp, "olho_metal", ec, (.04, .03, .04), M["aco"], subdiv=1))
            o.append(blob(lp, "brilho0", ec + V((0, -.035, 0)), (.01, .006, .01), M["brilho"], subdiv=1))
            continue
        o.append(blob(lp, f"olho{k}", ec, (.055, .04, .05), M["creme"], subdiv=2))
        o.append(blob(lp, f"pupila{k}", ec + V((0, -.035, 0)), (.026, .012, .028), M["carvao"], subdiv=1))
        o.append(blob(lp, f"brilho{k}", ec + V((.01, -.047, .012)), (.009, .005, .009), M["brilho"], subdiv=1))
    f = V(R["focinho"]).lerp(C, .22)
    o.append(limb(lp, "focinho", C + V((0, -.16, -.05)), f, .12, .055, verts=10, mat=M["creme"]))
    o.append(blob(lp, "nariz", f + V((0, -.01, .02)), (.04, .03, .03), M["carvao"], subdiv=1))
    if not worn:
        bone = lp.lathe("quepe", [(0, 0), (.13, 0), (.13, .09), (.1, .1), (0, .1)], segments=12, mat=M["casaca"])
        faixa = lp.lathe("faixa_quepe", [(.135, .01), (.14, .015), (.14, .04), (.135, .045)], segments=12, mat=M["dourado"])
        for x in (bone, faixa):
            x.location = C + V((.05, .02, .2))
            x.rotation_euler = (math.radians(-8), math.radians(14), 0)
            o.append(x)
    if jaw:
        o += tamborim_mandibula(lp, R, worn, M)
    return o


def tamborim_mandibula(lp, R, worn=False, M=None):
    M = M or tamborim_mats(lp, worn)
    h = V(R["bico_charneira"])
    q = V(R["focinho"]).lerp(V(R["cabeca"]), .22) + V((0, .05, -.06 if not worn else -.1))
    return [limb(lp, "mandibula", h, q, .07, .04, verts=8, mat=M["creme"])]


# ============================================================================== DONA CABRITA (cabra cantora)
def cabrita_mats(lp, worn=False):
    return _paleta(lp, {"pelo": ("#e4dccb", .9), "bege": ("#c2a27c", .85), "chifre": ("#8c7a5c", .6),
                        "vestido": ("#a8476e", .6), "perola": ("#f1ead7", .35), "escuro": ("#3a3330", .7),
                        "ambar": ("#d9a43a", .35)}, worn)


def cabrita_corpo(lp, R, worn=False, M=None):
    M = M or cabrita_mats(lp, worn)
    o = []
    corpete = lp.lathe("corpete", [(.18, .94), (.22, 1.08), (.24, 1.24), (.21, 1.38), (.14, 1.46), (0, 1.48)], segments=12, mat=M["vestido"])
    corpete.scale = (1, .85, 1)
    o.append(corpete)
    saia = lp.lathe("saia", [(0, .07), (.55, .07), (.56, .1), (.48, .3), (.36, .55), (.26, .8), (.19, .95), (0, .96)], segments=14, mat=M["vestido"])
    o.append(saia)
    if worn:
        o.append(jagged_ring(lp, "barra_rasgada", (0, 0, .1), (0, 0, -1), .565, .05, M["vestido"], teeth=12, amp=.6, seed=33))
    else:
        o.append(lp.lathe("babado", [(.555, .085), (.6, .1), (.58, .16), (.535, .15)], segments=14, mat=M["perola"]))
    o.append(lp.lathe("cinto", [(.19, .92), (.215, .93), (.215, .99), (.19, 1.0)], segments=12, mat=M["perola"]))
    o.append(limb(lp, "pescoco", (0, .0, 1.42), (0, -.04, 1.78), .075, .065, verts=8, mat=M["pelo"]))
    o.append(lp.lathe("gola", [(.09, 1.44), (.18, 1.47), (.13, 1.53), (.08, 1.52)], segments=12, mat=M["perola"]))
    for k in range(9):
        a = math.radians(200 + k * 17.5)
        o.append(blob(lp, f"perola{k}", (.105 * math.cos(a), -.01 + .1 * math.sin(a), 1.56), (.018, .018, .018), M["perola"], subdiv=1))
    for side in ("l", "r"):
        o.append(blob(lp, f"bufante_{side}", R[f"ombro_{side}"], (.1, .1, .09), M["vestido"], subdiv=2))
        o += _braco(lp, "c", R, side, M["pelo"], M["pelo"], .06, .05, .045, ombreira=False)
        o.append(blob(lp, f"casco_mao_{side}", R[f"mao_{side}"], (.05, .045, .06), M["escuro"], subdiv=1))
    for s in (-1, 1):
        o.append(blob(lp, f"casco_pe{s}", (s * .12, -.5, .05), (.07, .08, .05), M["escuro"], subdiv=1))
    # pedestal com microfone (torto e pendurado na versão gasta)
    base = V((.24, -.5, 0))
    topo = V((.24, -.5, 1.62))
    o.append(disc(lp, "base_pedestal", base + V((0, 0, .015)), (0, 0, 1), .17, .03, verts=12, mat=M["escuro"]))
    if worn:
        meio = V((.3, -.52, .9))
        o.append(limb(lp, "haste1", base, meio, .014, .014, verts=6, mat=M["aco"]))
        o.append(limb(lp, "haste2", meio, V((.14, -.62, 1.5)), .014, .014, verts=6, mat=M["aco"]))
        o.append(lp.tube("fio_mic", [V((.14, -.62, 1.5)), V((.12, -.64, 1.36)), V((.12, -.66, 1.25))], radius=.006, sides=4, mat=M["escuro"]))
        o.append(blob(lp, "microfone", V((.12, -.66, 1.22)), (.035, .035, .05), M["aco"], subdiv=1))
    else:
        o.append(limb(lp, "haste", base, topo, .014, .012, verts=6, mat=M["aco"]))
        o.append(limb(lp, "braco_mic", topo, V((.08, -.47, 1.71)), .012, .012, verts=6, mat=M["aco"]))
        o.append(blob(lp, "microfone", V((.06, -.47, 1.73)), (.035, .035, .05), M["aco"], subdiv=1))
    if worn:
        _buraco_peito(lp, o, ("corpete",), (-.06, -.18, 1.18), .09, M["escuro"], M["aco"], M["vestido"])
    return o


def cabrita_cabeca(lp, R, worn=False, M=None, jaw=True):
    M = M or cabrita_mats(lp, worn)
    C = V(R["cabeca"])
    f = V(R["focinho"])
    o = [blob(lp, "cranio", C, (.18, .2, .2), M["pelo"], jit=.02, seed=81),
         limb(lp, "focinho", C + V((0, -.08, -.03)), f, .12, .06, verts=10, mat=M["pelo"]),
         blob(lp, "nariz", f + V((0, -.01, .025)), (.04, .025, .028), M["escuro"], subdiv=1),
         blob(lp, "franja", C + V((0, -.06, .17)), (.12, .09, .06), M["bege"], subdiv=2, jit=.06, seed=82)]
    for s in (-1, 1):
        o.append(limb(lp, f"bochecha{s}", C + V((s * .07, -.13, -.06)), f + V((s * .03, .03, -.02)), .05, .03, verts=6, mat=M["bege"]))
    for k, ec in enumerate(R["olhos"]):
        ec = V(ec)
        s = -1 if k == 0 else 1
        n = (s * .55, -1, 0)
        o.append(disc(lp, f"iris{k}", ec, n, .045, .03, verts=12, mat=M["ambar"]))
        o.append(lp.box(f"pupila{k}", (.05, .01, .014), ec + V((s * .008, -.018, 0)), rot=(0, 0, s * -28), mat=M["escuro"]))
        o.append(blob(lp, f"brilho{k}", ec + V((s * .002, -.024, .018)), (.008, .005, .008), M["brilho"], subdiv=1))
        for c in range(3):
            o.append(limb(lp, f"cilio{k}{c}", ec + V((s * (c * .02 - .015), -.02, .04)), ec + V((s * (c * .03 - .01), -.03, .075)), .006, .002, verts=4, mat=M["escuro"]))
        if not (worn and k == 0):
            pts = [(0, -.035), (.14, -.03), (.2, 0), (.14, .03), (0, .035)]
            orelha = lp.extrude_profile(f"orelha{k}", [(s * x, z) for x, z in pts], depth=.03,
                                        loc=C + V((s * .16, .0, .02)), rot=(0, s * 20, 0), mat=M["pelo"])
            o.append(orelha)
    for k, s in enumerate((-1, 1)):
        segs = [V((s * .07, .0, 2.07)), V((s * .1, .1, 2.2)), V((s * .13, .25, 2.2)), V((s * .14, .34, 2.07))]
        n = 1 if (worn and s > 0) else 3
        for i in range(n):
            o.append(limb(lp, f"chifre{k}{i}", segs[i], segs[i + 1], .045 - i * .011, .034 - i * .011, verts=8, mat=M["chifre"]))
        if n == 1:
            o.append(jagged_ring(lp, "chifre_quebrado", segs[1], segs[1] - segs[0], .034, .03, M["chifre"], teeth=6, amp=.5, seed=85))
    if jaw:
        o += cabrita_mandibula(lp, R, worn, M)
    return o


def cabrita_mandibula(lp, R, worn=False, M=None):
    M = M or cabrita_mats(lp, worn)
    h = V(R["bico_charneira"])
    q = V(R["focinho"]) + V((0, .06, -.08 if not worn else -.13))
    return [limb(lp, "mandibula", h, q, .07, .05, verts=8, mat=M["pelo"]),
            lp.extrude_profile("barbicha", [(-.035, 0), (.035, 0), (.01, -.12), (-.01, -.13)], depth=.03,
                               loc=q + V((0, .02, -.02)), mat=M["bege"])]


# ============================================================================== DENTUÇO (crocodilo mágico)
def dentuco_mats(lp, worn=False):
    return _paleta(lp, {"verde": ("#4f7a3c", .75), "verde_esc": ("#34552a", .8), "barriga": ("#c9c48a", .8),
                        "dente": ("#efe8d6", .4), "capa": ("#1f2540", .7), "vermelho": ("#9e2a2b", .7),
                        "preto": ("#2b2a30", .6), "dourado": ("#d1a640", .45)}, worn)


def dentuco_corpo(lp, R, worn=False, M=None):
    M = M or dentuco_mats(lp, worn)
    o = []
    t = lp.lathe("tronco", [(0, .66), (.26, .68), (.36, .8), (.4, .98), (.39, 1.18), (.34, 1.34), (.24, 1.48), (0, 1.55)], segments=12, mat=M["verde"])
    t.scale = (1, .82, 1)
    t.location = (0, .06, 0)
    o.append(t)
    o.append(blob(lp, "barriga", (0, -.2, 1.02), (.25, .12, .32), M["barriga"], jit=.015, seed=91))
    for k in range(4):
        o.append(lp.box(f"sulco{k}", (.28 - abs(k - 1.5) * .05, .02, .012), (0, -.315, .86 + k * .1), mat=M["verde_esc"]))
    colete = lp.lathe("colete", [(.37, 1.0), (.395, 1.16), (.35, 1.32), (.26, 1.46), (0, 1.5)], segments=12, mat=M["preto"])
    colete.scale = (1, .86, 1)
    colete.location = (0, .06, 0)
    o.append(cut(lp, colete, lp.box("corte", (.3, .5, .7), (0, -.32, 1.2), mat=M["preto"])))
    for s in (-1, 1):
        o.append(limb(lp, f"gravata{s}", (s * .1, -.25, 1.47), (0, -.26, 1.47), .05, .014, verts=4, mat=M["dourado"]))
    # capa de gola alta: painéis de fora (escuro) e forro (vermelho) 2 cm para dentro
    for k, (pts, loc, rz) in enumerate((([(-.45, 0), (.45, 0), (.62, -1.0), (-.62, -1.0)], (0, .36, 1.46), 0),
                                        ([(-.2, 0), (.2, 0), (.3, -.95), (-.25, -.95)], (-.4, .2, 1.44), 62),
                                        ([(-.2, 0), (.2, 0), (.25, -.95), (-.3, -.95)], (.4, .2, 1.44), -62))):
        if worn:
            pts = pts[:2] + [(pts[2][0], pts[2][1] * .9), (0, pts[2][1] * .7), (pts[3][0], pts[3][1] * .95)]
        o.append(lp.extrude_profile(f"capa{k}", pts, depth=.03, loc=loc, rot=(8, 0, rz), mat=M["capa"]))
        n = V((0, -1, 0))
        n.rotate(__import__("mathutils").Euler((0, 0, math.radians(rz))))
        o.append(lp.extrude_profile(f"forro{k}", [(x * .94, z * .97) for x, z in pts], depth=.012,
                                    loc=V(loc) + n * .022, rot=(8, 0, rz), mat=M["vermelho"]))
    for s in (-1, 1):
        o.append(lp.extrude_profile(f"gola{s}", [(s * x, z) for x, z in [(0, 0), (.24, 0), (.3, .36), (.05, .22)]], depth=.025,
                                    loc=(s * .08, .24, 1.5), rot=(-15, 0, s * 25), mat=M["vermelho"]))
    for side in ("l", "r"):
        o += _braco(lp, "d", R, side, M["preto"], M["preto"], .1, .085, .07)
        el, ha = V(R[f"cotovelo_{side}"]), V(R[f"mao_{side}"])
        o.append(disc(lp, f"punho_{side}", el + (ha - el) * .9, ha - el, .075, .05, verts=8, mat=M["dente"]))
        o += _mao_garra(lp, f"mao_{side}", R[f"mao_{side}"], R[f"cotovelo_{side}"], M["verde"], unha=M["dente"], n=4, comp=.07, r=.022)
    hr = V(R["mao_r"])
    o.append(limb(lp, "varinha", hr + V((-.02, .03, -.05)), hr + V((.1, -.2, .26)), .012, .012, verts=6, mat=M["preto"]))
    o.append(limb(lp, "ponta_varinha", hr + V((.1, -.2, .26)), hr + V((.115, -.225, .3)), .013, .013, verts=6, mat=M["dente"]))
    for side in ("l", "r"):
        o += _perna(lp, "d", R, side, M["verde"], M["verde"], M["verde_esc"], .15, .12, .09, (.12, .19, .06), garras=M["dente"])
    pts = [V((0, .4, .7)), V((0, .75, .45)), V((0, 1.05, .2)), V((0, 1.3, .1))]
    for k in range(3):
        o.append(limb(lp, f"cauda{k}", pts[k], pts[k + 1], .17 - k * .05, .12 - k * .05, verts=8, mat=M["verde"]))
    for k in range(6):
        p = pts[0].lerp(pts[3], (k + .5) / 6) + V((0, 0, .16 - k * .03))
        o.append(limb(lp, f"crista{k}", p, p + V((0, .03, .07)), .03, 0, verts=4, mat=M["verde_esc"]))
    if worn:
        side = "l"
        o = _remover(o, (f"d_antebraco_{side}",))
        o += _rasgo_antebraco(lp, "rasgo", R, side, M["preto"], M["aco"], M["vermelho"])
        _buraco_peito(lp, o, ("tronco", "barriga"), (-.12, -.27, 1.08), .11, M["preto"], M["aco"], M["vermelho"])
    return o


def dentuco_cabeca(lp, R, worn=False, M=None, jaw=True):
    M = M or dentuco_mats(lp, worn)
    C = V(R["cabeca"])
    f = V(R["focinho"])
    o = [blob(lp, "cranio", C, (.27, .25, .19), M["verde"], jit=.02, seed=101)]
    sup = lp.box("maxila", (.2, .48, .1), ((C.x + f.x) / 2, (C.y - .12 + f.y) / 2, 1.7), mat=M["verde"], bevel_width=.02)
    lp.taper(sup, 1.55, "y")
    o.append(sup)
    for s in (-1, 1):
        o.append(blob(lp, f"narina{s}", f + V((s * .04, .05, .07)), (.03, .03, .025), M["verde_esc"], subdiv=1))
    for k, ec in enumerate(R["olhos"]):
        ec = V(ec)
        o.append(blob(lp, f"monte{k}", ec + V((0, .03, -.02)), (.09, .09, .075), M["verde"], subdiv=2))
        if worn and k == 1:
            o.append(blob(lp, "olho_metal", ec, (.04, .03, .04), M["aco"], subdiv=1))
            o.append(blob(lp, "brilho1", ec + V((0, -.035, 0)), (.009, .006, .009), M["brilho"], subdiv=1))
            continue
        o.append(blob(lp, f"olho{k}", ec, (.055, .045, .05), M["dourado"], subdiv=2))
        o.append(lp.box(f"pupila{k}", (.012, .01, .06), ec + V((0, -.044, 0)), mat=M["preto"]))
        o.append(blob(lp, f"brilho{k}", ec + V((.015, -.05, .015)), (.008, .005, .008), M["brilho"], subdiv=1))
    falt = {2, 5, 9} if worn else set()
    for s in (-1, 1):
        for k in range(6):
            if k + (0 if s < 0 else 6) in falt:
                continue
            y = -.22 - k * .07
            x = s * (.095 - k * .006)
            o.append(limb(lp, f"dente{s}{k}", (x, y, 1.66), (x, y, 1.6), .016, 0, verts=4, mat=M["dente"]))
    for s in (-1, 1):
        o.append(limb(lp, f"dentuco{s}", f + V((s * .03, .03, -.02)), f + V((s * .033, .02, -.1)), .028, .008, verts=5, mat=M["dente"]))
    cart = lp.lathe("cartola", [(0, 0), (.25, 0), (.26, .015), (.155, .022), (.15, .42), (0, .42)], segments=12, mat=M["preto"])
    faixa = lp.lathe("faixa", [(.152, .03), (.158, .035), (.158, .09), (.152, .095)], segments=12, mat=M["dourado"])
    if worn:
        rnd = random.Random(103)
        for v in cart.data.vertices:
            if v.co.z > .3:
                v.co.z -= rnd.uniform(.03, .12)
                v.co.x += rnd.uniform(-.03, .03)
    for x in (cart, faixa):
        x.location = C + V((0, .06, .16))
        x.rotation_euler = (math.radians(-12), 0, math.radians(4))
        o.append(x)
    estrela = lp.extrude_profile("estrela", mk.star(.04, .017), depth=.01, loc=C + V((0, -.105, .24)), rot=(-12, 0, 0), mat=M["dourado"])
    o.append(estrela)
    if jaw:
        o += dentuco_mandibula(lp, R, worn, M)
    return o


def dentuco_mandibula(lp, R, worn=False, M=None):
    M = M or dentuco_mats(lp, worn)
    h = V(R["bico_charneira"])
    f = V(R["focinho"])
    low = lp.box("mandibula", (.18, .46, .07), (0, (h.y + f.y) / 2 + .02, 1.6 if not worn else 1.57), rot=(0 if not worn else -6, 0, 0),
                 mat=M["verde"], bevel_width=.015)
    lp.taper(low, 1.5, "y")
    o = [low]
    for s in (-1, 1):
        for k in range(5):
            y = -.24 - k * .075
            x = s * (.08 - k * .006)
            o.append(limb(lp, f"dente_inf{s}{k}", (x, y, 1.62), (x, y, 1.67), .014, 0, verts=4, mat=M["dente"]))
    return o


# ============================================================================== CÃO DE COBRE (traje vestível)
def cao_mats(lp, worn=False):
    M = _paleta(lp, {"cobre": ("#b8733c", .45), "cobre_esc": ("#7d4a26", .55), "patina": ("#5f9a85", .8),
                     "latao": ("#c29a45", .4), "buraco": ("#141317", 1.0), "nariz": ("#2b2626", .6)}, False)
    if worn:
        M["cobre"] = _m(lp, "cobre", "#8f5d36", .6)
        M["mola"] = _m(lp, "mola", "#8a5233", .7)
    else:
        M["mola"] = _m(lp, "mola", "#a7acb3", .35, metallic=.4)
    return M


def _mola_trava(lp, nome, p, eixo, M, solta=False):
    """Trava de mola exposta: mola + duas placas + pino vermelho. eixo: 'z' (pescoço/peito) ou 'x' (ombro)."""
    p = V(p)
    o = []
    m = helix(lp, nome, (0, 0, 0), .03, .1, 4, .007, pts_per_turn=6, sides=4, mat=M["mola"])
    rot = (0, math.radians(90), 0) if eixo == "x" else (0, 0, 0)
    if solta:
        rot = (math.radians(50), math.radians(30), 0)
    m.rotation_euler = rot
    m.location = p - (V((.05, 0, 0)) if eixo == "x" else V((0, 0, .05)))
    o.append(m)
    for k, d in enumerate((-.055, .055)):
        off = V((d, 0, 0)) if eixo == "x" else V((0, 0, d))
        o.append(lp.box(f"{nome}_placa{k}", (.07, .06, .014) if eixo == "z" else (.014, .06, .07), p + off, mat=M["latao"], bevel_width=.003))
    o.append(lp.box(f"{nome}_pino", (.02, .012, .02), p + V((0, -.04, 0)), mat=M["nariz"]))
    return o


def cao_corpo(lp, R, worn=False, M=None):
    M = M or cao_mats(lp, worn)
    o = []
    t = lp.lathe("tronco", [(0, .9), (.22, .92), (.3, 1.0), (.32, 1.2), (.31, 1.4), (.26, 1.55), (.16, 1.63), (0, 1.66)], segments=14, mat=M["cobre"])
    t.scale = (1, .8, 1)
    o.append(t)
    peito = lp.box("placa_peito", (.36, .06, .34), (0, -.235, 1.25), mat=M["cobre_esc"], bevel_width=.025)
    lp.taper(peito, .85, "z")
    o.append(peito)
    for k, z in enumerate((1.02, 1.5)):
        for i in range(8):
            a = 2 * math.pi * (i + .5) / 8
            r = .315 if k == 0 else .27
            o.append(blob(lp, f"rebite{k}{i}", (r * math.cos(a), r * .8 * math.sin(a), z), (.014, .014, .014), M["latao"], subdiv=1))
    o.append(lp.lathe("anel_pescoco", [(.16, 1.58), (.2, 1.6), (.2, 1.68), (.15, 1.7)], segments=12, mat=M["cobre_esc"]))
    o.append(lp.lathe("coleira", [(.165, 1.52), (.205, 1.53), (.205, 1.57), (.165, 1.58)], segments=12, mat=M["nariz"]))
    o.append(disc(lp, "plaquinha", (0, -.2, 1.47), (0, -1, 0), .035, .01, verts=10, mat=M["latao"]))
    for k, (p, eixo) in enumerate(((R["molas"]["pescoco_l"], "z"), (R["molas"]["pescoco_r"], "z"), (R["molas"]["ombro_l"], "x"),
                                   (R["molas"]["ombro_r"], "x"), (R["molas"]["peito"], "z"))):
        o += _mola_trava(lp, f"trava{k}", p, eixo, M, solta=(worn and k == 3))
    for side in ("l", "r"):
        sh, el, ha = V(R[f"ombro_{side}"]), V(R[f"cotovelo_{side}"]), V(R[f"mao_{side}"])
        o.append(blob(lp, f"ombreira_{side}", sh, (.11, .11, .1), M["cobre"], subdiv=2))
        o.append(limb(lp, f"braco_{side}", sh, el, .085, .075, verts=10, mat=M["cobre"]))
        o.append(disc(lp, f"junta_cot_{side}", el, ha - sh, .085, .06, verts=10, mat=M["cobre_esc"]))
        o.append(limb(lp, f"antebraco_{side}", el, ha, .072, .062, verts=10, mat=M["cobre"]))
        o.append(disc(lp, f"punho_{side}", ha + (el - ha) * .12, ha - el, .07, .04, verts=10, mat=M["cobre_esc"]))
        o += _mao_garra(lp, f"mao_{side}", ha, el, M["cobre"], n=4, comp=.06, r=.024)
    for side in ("l", "r"):
        hp, kn, an = V(R[f"quadril_{side}"]), V(R[f"joelho_{side}"]), V(R[f"tornozelo_{side}"])
        o.append(limb(lp, f"coxa_{side}", hp, kn, .11, .095, verts=10, mat=M["cobre"]))
        o.append(disc(lp, f"joelheira_{side}", kn, (0, -1, .2), .1, .07, verts=10, mat=M["cobre_esc"]))
        o.append(limb(lp, f"canela_{side}", kn, an, .09, .08, verts=10, mat=M["cobre"]))
        o.append(blob(lp, f"bota_{side}", (an.x, an.y - .06, .07), (.11, .17, .08), M["cobre_esc"], subdiv=2))
    rnd = random.Random(111 if not worn else 112)
    n_pat = 7 if not worn else 14
    for k in range(n_pat):
        a = rnd.uniform(0, 2 * math.pi)
        z = rnd.uniform(.95, 1.6)
        r = .3 if z < 1.5 else .24
        p = V((r * math.cos(a), r * .8 * math.sin(a), z))
        nrm = V((math.cos(a), math.sin(a) / .8, 0)).normalized()
        o.append(disc(lp, f"patina{k}", p, nrm, rnd.uniform(.04, .075), .012, verts=7, mat=M["patina"]))
    return o


def cao_cabeca(lp, R, worn=False, M=None, jaw=True):
    M = M or cao_mats(lp, worn)
    C = V(R["cabeca"])
    f = V(R["focinho"])
    o = [blob(lp, "cranio", C, (.25, .23, .23), M["cobre"], jit=.015 if not worn else .04, seed=121),
         blob(lp, "focinho", (0, (C.y + f.y) / 2 - .05, f.z), (.12, .2, .1), M["cobre"], subdiv=2),
         blob(lp, "nariz", f + V((0, .0, .03)), (.055, .04, .04), M["nariz"], subdiv=2)]
    for k, ec in enumerate(R["olhos"]):
        ec = V(ec)
        o.append(disc(lp, f"aro_olho{k}", ec + V((0, .005, 0)), (0, -1, 0), .068, .03, verts=12, mat=M["cobre_esc"]))
        o.append(disc(lp, f"buraco_olho{k}", ec + V((0, -.004, 0)), (0, -1, 0), .05, .03, verts=12, mat=M["buraco"]))
        o.append(blob(lp, f"brilho{k}", ec + V((0, -.02, -.01)), (.007, .004, .007), M["brilho"], subdiv=1))
        s = -1 if k == 0 else 1
        o.append(lp.box(f"sobrancelha{k}", (.08, .02, .018), ec + V((0, -.03, .07)), rot=(0, s * -12, 0), mat=M["cobre_esc"], bevel_width=.004))
    for k, s in enumerate((-1, 1)):
        comp = .36 if not (worn and s > 0) else .13
        orelha = lp.extrude_profile(f"orelha{k}", [(-.07, 0), (.07, 0), (.09, -comp * .7), (.03, -comp), (-.05, -comp * .95), (-.08, -comp * .6)],
                                    depth=.035, loc=C + V((s * .265, .02, .12)), rot=(0, s * -8, 90), mat=M["cobre_esc"])
        o.append(orelha)
        o.append(disc(lp, f"rebite_orelha{k}", C + V((s * .285, .02, .1)), (s, 0, 0), .02, .02, verts=6, mat=M["latao"]))
    for k in range(3 if not worn else 7):
        rnd = random.Random(130 + k)
        a = rnd.uniform(-2.4, 2.4)
        z = rnd.uniform(-.06, .12)
        nrm = V((math.sin(a), -math.cos(a), z * 2)).normalized()
        o.append(disc(lp, f"patina_c{k}", C + V((nrm.x * .245, nrm.y * .225, nrm.z * .225)), nrm, .045, .012, verts=7, mat=M["patina"]))
    if worn:
        o.append(lp.box("rachadura", (.012, .16, .01), (.04, f.y + .08, f.z + .09), rot=(0, 0, 24), mat=M["buraco"]))
    if jaw:
        o += cao_mandibula(lp, R, worn, M)
    return o


def cao_mandibula(lp, R, worn=False, M=None):
    M = M or cao_mats(lp, worn)
    h = V(R["bico_charneira"])
    return [limb(lp, "mandibula", h, V(R["focinho"]) + V((0, .06, -.08)), .085, .05, verts=10, mat=M["cobre_esc"])]


# ============================================================================== receitas
PERSONAGENS = {
    "tamborim": (tamborim_mats, tamborim_corpo, tamborim_cabeca, tamborim_mandibula),
    "cabrita": (cabrita_mats, cabrita_corpo, cabrita_cabeca, cabrita_mandibula),
    "dentuco": (dentuco_mats, dentuco_corpo, dentuco_cabeca, dentuco_mandibula),
    "cao": (cao_mats, cao_corpo, cao_cabeca, cao_mandibula),
}


def receita_personagem(lp, pid: str, parte: str):
    """parte: chr | desgastado | endo | pele | mascara | mandibula | mandibula_desgastada"""
    R = mk.rig(pid)
    mats, corpo, cabeca, mand = PERSONAGENS[pid]
    worn = parte in ("desgastado", "mandibula_desgastada")
    if parte == "endo":
        return mk.finalize(lp, f"chr_{pid}_endo", build_endo(lp, R, extra_molas=(pid == "cao")), target_tris=5000, smooth_angle=35,
                           origin="NONE", ao=True)
    M = mats(lp, worn)
    if parte == "pele":
        return mk.finalize(lp, f"chr_{pid}_pele", corpo(lp, R, False, M), target_tris=5000, smooth_angle=40, origin="NONE", ao=True)
    if parte == "mascara":
        return mk.finalize(lp, f"prop_mascara_{pid}", cabeca(lp, R, False, M, jaw=True), target_tris=1000, smooth_angle=40,
                           origin="NONE", ao=True)
    if parte.startswith("mandibula"):
        nome = f"sm_{pid}_mandibula" + ("_desgastada" if worn else "")
        return mk.finalize(lp, nome, mand(lp, R, worn, M), target_tris=300, smooth_angle=40, origin="NONE")
    nome = f"chr_{pid}" + ("_desgastado" if worn else "")
    return mk.finalize(lp, nome, corpo(lp, R, worn, M) + cabeca(lp, R, worn, M, jaw=False), target_tris=5000, smooth_angle=40,
                       origin="NONE", ao=True)
