"""Makes the Portugal Portuguese translation from the Brazilian one.

Applies the regular differences (gerunds become "a + infinitive", vocabulary like autocarro, telemóvel,
presidente da câmara, separador, accents like eletrónico), then the hand-written fixes in PT_FIXES, which
always win. Run it again whenever pt-BR.json changes.

Usage: python3 tools/make_pt_pt.py
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "TownSimulator/Resources/Lang/pt-BR.json"
OUT = ROOT / "TownSimulator/Resources/Lang/pt-PT.json"

# Whole words or phrases, matched case-sensitively; the capitalised form is added automatically.
WORDS = [
    ("presentes de Natal", "presentes de Natal"),
    ("café da manhã", "pequeno-almoço"),
    ("trem de carga", "comboio de mercadorias"),
    ("Estação de Trem", "Estação de Comboios"),
    ("ônibus", "autocarro"), ("Ônibus", "Autocarro"),
    ("trens", "comboios"), ("trem", "comboio"),
    ("celular", "telemóvel"),
    ("geladeiras", "frigoríficos"), ("geladeira", "frigorífico"),
    ("fazendeiro", "agricultor"), ("fazendas", "quintas"), ("fazenda", "quinta"),
    ("esportes", "desportos"), ("esporte", "desporto"),
    ("sorvete", "gelado"), ("suco", "sumo"),
    ("caminhão", "camião"), ("Caminhão", "Camião"),
    ("cachorros", "cães"), ("cachorro", "cão"),
    ("prédios", "edifícios"), ("prédio", "edifício"),
    ("Prefeitura", "Câmara Municipal"), ("prefeitura", "câmara municipal"),
    ("Ajustes", "Definições"),
    ("ingressos", "bilhetes"), ("ingresso", "bilhete"),
    ("lanchinhos", "petiscos"),
    ("gibis", "bandas desenhadas"),
    ("garoa", "chuvisco"),
    ("cardápio", "menu"),
    ("macarrão", "massa"),
    ("sacolas", "sacos"),
    ("maquete", "maqueta"),
    ("geleia", "compota"),
    ("Lanchonete", "Snack-Bar"), ("Shopping", "Centro Comercial"),
    ("Usina", "Central"), ("usina", "central"),
    ("grama", "relva"),
    ("bravos", "zangados"), ("bravas", "zangadas"), ("bravo", "zangado"), ("brava", "zangada"),
    ("joinha", "polegar para cima"),
    ("Valeu", "Obrigado"),
    ("Tô dentro", "Estou dentro"),
    ("Tá bom", "Está bem"), ("tá bom", "está bem"),
    ("legal", "fixe"), ("Legal", "Fixe"),
    ("fofoqueiros", "coscuvilheiros"), ("fofocas", "mexericos"), ("fofoca", "mexerico"),
    ("Doces ou travessuras", "Doçura ou travessura"), ("doces ou travessuras", "doçura ou travessura"),
    ("tela", "ecrã"),
    ("show de talentos", "espetáculo de talentos"), ("show", "espetáculo"), ("shows", "espetáculos"),
    ("Oi", "Olá"), ("Tchau", "Adeus"),
    ("vc tbm", "tu tb"),
    ("aff", "uff"), ("Aff", "Uff"),
    ("pra ", "para "),
    ("time da casa", "equipa da casa"), ("equipes", "equipas"), ("equipe", "equipa"),
    ("bala", "rebuçado"), ("Bala", "Rebuçado"),
    ("Sítio", "Herdade"),
]

GERUND_SKIP = {"quando", "lindo", "fundo", "segundo", "mundo", "bando", "comando", "brando", "tremendo", "estupendo",
               "horrendo", "profundo", "vagabundo", "Quando", "Fundo", "Mundo", "Segundo", "redondo", "rotundo"}


def infinitive(g):
    low = g.lower()
    special = {"pondo": "pôr", "rindo": "rir", "vindo": "vir", "indo": "ir", "sorrindo": "sorrir"}
    if low in special:
        return special[low]
    for end, inf in (("ando", "ar"), ("endo", "er"), ("indo", "ir")):
        if low.endswith(end):
            return low[: -len(end)] + inf
    return low


CLITIC_SKIP = {"Não", "Que", "Quem", "Já", "Nunca", "Também", "Só", "Ninguém", "Tudo", "Sempre", "Quando", "Se", "Como",
               "Onde", "Ainda", "Talvez", "Bem", "Nem", "Isso", "Aqui", "Lá", "Mas", "E", "Porque", "Pois", "Se"}


def clitics(s):
    """Portugal puts me/te/se/lhe/nos after the verb: "Você convenceu-me", "%@ dá-te um abraço", "pode ferir-se"."""
    # With a gerund: "estou me sentindo" -> "estou a sentir-me".
    s = re.sub(r"\b(me|te|se|nos|lhe) ([a-zà-ÿ]+(?:ando|endo|indo))\b",
               lambda m: "a " + infinitive(m.group(2)) + "-" + m.group(1), s)
    # After modal verbs: "pode se ferir" -> "pode ferir-se".
    s = re.sub(r"\b(pode|podem|vai|vão|quer|querem|precisa|precisam|deve|devem|consegue|conseguem|vou|vamos) (me|te|se|nos|lhe) ([a-zà-ÿ]+(?:ar|er|ir|ôr))\b",
               r"\1 \3-\2", s)
    # After a name, %@ or "você": "%@ te dá" -> "%@ dá-te".
    def rep(m):
        before, clitic, verb = m.group(1), m.group(2), m.group(3)
        if before in CLITIC_SKIP or verb in ("que", "de", "a", "o", "um", "uma", "e"):
            return m.group(0)
        return f"{before} {verb}-{clitic}"
    s = re.sub(r"(%@|\b[Vv]ocê|\b[A-ZÀ-Ý][a-zà-ÿ]+) (me|te|se|lhe|nos) ([a-zà-ÿ]+)\b", rep, s)
    # At the start of a sentence: "Me conta" -> "Conta-me". "Se" usually means "if", so only known verbs.
    s = re.sub(r"(^|[.!?]\s+)(Me|Te|Lhe|Nos) ([a-zà-ÿ]+)",
               lambda m: m.group(1) + m.group(3).capitalize() + "-" + m.group(2).lower(), s)
    reflexive = "mudou|mudaram|sente|sentem|machucou|feriu|divertiu|divertiram|perdeu|perderam|recuperou|levantou|sentou|casou|ajoelha|encosta"
    s = re.sub(r"(^|[.!?]\s+)Se (" + reflexive + r")\b", lambda m: m.group(1) + m.group(2).capitalize() + "-se", s)
    return s


def gerunds(s):
    def rep(m):
        word = m.group(0)
        if word in GERUND_SKIP or len(word) < 5:
            return word
        inf = infinitive(word)
        return ("A " if word[0].isupper() else "a ") + inf
    return re.sub(r"(?<![-\wÀ-ÿ])[A-Za-zÀ-ÿ]+(?:ando|endo|indo)\b", rep, s)


ACCENT_KEEP = {"têm", "vêm", "contêm", "mantêm", "detêm", "provêm", "convêm", "bênção", "Têm", "Vêm"}


def accents(s):
    # Portugal writes eletrónico, género, anémona, bebé; ê before "nc" (emergência) stays.
    def rep(m):
        w = m.group(0)
        if w in ACCENT_KEEP:
            return w
        return re.sub(r"([ôêÔ])([mn])(?=[aeiouáéíóú])", lambda x: {"ô": "ó", "ê": "é", "Ô": "Ó"}[x.group(1)] + x.group(2), w)
    s = re.sub(r"\b\w*(?:ôm|ôn|êm|ên|Ôm|Ôn)\w*\b", rep, s)
    return re.sub(r"\bbebê", "bebé", s).replace("Bebê", "Bebé")


def prefeito(s):
    s = re.sub(r",\s*prefeito([.!?,])", r", senhor presidente\1", s)
    s = re.sub(r"\bPrefeito([!,])", r"Senhor presidente\1", s)
    s = re.sub(r"\bPrefeita (?=[A-Z])", "Presidente ", s)
    s = re.sub(r"\bPrefeito (?=[A-Z])", "Presidente ", s)
    s = re.sub(r"\bprefeitos\b", "presidentes da câmara", s)
    s = re.sub(r"\bprefeito\b", "presidente da câmara", s)
    s = re.sub(r"\bPrefeito\b", "Presidente da câmara", s)
    return s


def tabs(s):
    s = re.sub(r"\b(N|n)a aba\b", lambda m: ("N" if m.group(1) == "N" else "n") + "o separador", s)
    s = re.sub(r"\b(D|d)a aba\b", lambda m: ("D" if m.group(1) == "D" else "d") + "o separador", s)
    s = re.sub(r"\b(P|p)ela aba\b", lambda m: ("P" if m.group(1) == "P" else "p") + "elo separador", s)
    s = re.sub(r"\bA aba\b", "O separador", s)
    s = re.sub(r"\ba aba\b", "o separador", s)
    s = re.sub(r"\bAs abas\b", "Os separadores", s)
    s = re.sub(r"\babas\b", "separadores", s)
    s = re.sub(r"\baba\b", "separador", s)
    s = re.sub(r"\bNa primeira ecrã\b", "No primeiro ecrã", s)
    return s


def possessives(s):
    # Portugal puts an article before possessives at the start of a sentence.
    s = re.sub(r"(^|[.!?]\s+)Seus\b", r"\1Os seus", s)
    s = re.sub(r"(^|[.!?]\s+)Suas\b", r"\1As suas", s)
    s = re.sub(r"(^|[.!?]\s+)Seu\b", r"\1O seu", s)
    s = re.sub(r"(^|[.!?]\s+)Sua\b", r"\1A sua", s)
    s = re.sub(r"(^|[.!?]\s+)\{Seu\}", r"\1{O} {seu}", s)
    return s


def words(s):
    for a, b in WORDS:
        s = re.sub(r"(?<![\wÀ-ÿ])" + re.escape(a) + r"(?![\wÀ-ÿ])", b, s)
    s = re.sub(r"(?<![\wÀ-ÿ])tá(?![\wÀ-ÿ])", "está", s)
    s = re.sub(r"(?<![\wÀ-ÿ])Tá(?![\wÀ-ÿ])", "Está bem", s)
    return s


def convert(s):
    s = words(s)
    s = prefeito(s)
    s = tabs(s)
    s = clitics(s)
    s = gerunds(s)
    s = accents(s)
    s = possessives(s)
    # Things the rules above make awkward.
    s = s.replace("uma ecrã", "um ecrã").replace("na ecrã", "no ecrã").replace("a ecrã", "o ecrã")
    s = s.replace("nas frigoríficos", "nos frigoríficos").replace("as frigoríficos", "os frigoríficos")
    s = s.replace("o espetáculo começa", "o espetáculo começa").replace("um espetáculo semanal", "um espetáculo semanal")
    s = s.replace("O equipa", "A equipa").replace("o equipa", "a equipa").replace("do equipa", "da equipa")
    return s


PT_FIXES = {
    "You left %@ on read. They noticed.": "Deixou %@ sem resposta. Reparou.",
    "%@ the %@ was voted cutest resident again.": "%@, %@, foi eleito o morador mais querido outra vez.",
    "Your team won the big game and the whole city is celebrating.": "A sua equipa ganhou o grande jogo e a cidade inteira está a festejar.",
    "The Embarrassing Nickname": "Alcunha Embaraçosa",
    "{a} says {b} told the whole town their childhood nickname.": "{a} diz que {b} contou à cidade inteira a alcunha de infância de {a}.",
    "{b} says it's a cute nickname and everyone loves it.": "{b} diz que é uma alcunha querida e que toda a gente adora.",
    "{b} says sorry in the newspaper, and the nickname is retired.": "{b} pede desculpa no jornal, e a alcunha é reformada.",
    "Did you hear %@ has a crush on somebody?! Don't tell anyone I told you.": "Sabia que %@ tem um fraquinho por alguém?! Não diga a ninguém que fui eu que lhe contei.",
    "Room for rent. View of the %@, if you squint.": "Aluga-se quarto. Vista para {o} %@, se semicerrar os olhos.",
    "How does the moon cut its hair? Eclipse it.": "Porque é que a lua foi ao barbeiro? Para fazer o eclipse.",
    "Ha ha! You're the best, mayor!": "Ahahah! É o maior, senhor presidente!",
    "Rise and shine, %@!": "Bom dia, %@! Hora de acordar!",
    "Seen in town": "Visto na cidade",
    "%@: \"ugh fine\"": "%@: \"uff pronto\"",
    "\"oh sorry!! u too\"": "\"ah desculpa!! tu tb\"",
    "hey is this the pizza place? i want 3 large ones": "olá é da pizzaria? quero 3 grandes",
    "can i stay out late tonight. everyone else is": "posso ficar fora até tarde hoje. toda a gente vai",
    "Bedroom": "Quarto",
    "Rooms": "Divisões",
    "You got a new room: the %@!": "Ganhou uma divisão nova: {o} %@!",
    "Living room": "Sala de estar",
    "Pick a name up to 20 letters.": "Escolha um nome com até 20 letras.",
    "Same as my phone": "Igual ao do meu telemóvel",
    "Mayor": "Presidente da câmara",
    "Your buildings": "Seus edifícios",
    "Everyone is still tired from the last one. Ready in %@.": "Toda a gente ainda está cansada da última. Fica pronto em %@.",
}

GENERAL = [
    (r"\bna geladeira\b", "no frigorífico"), (r"\bda geladeira\b", "do frigorífico"), (r"\ba geladeira\b", "o frigorífico"),
    (r"\bmuitos cômodos\b", "muitas divisões"), (r"\bos cômodos\b", "as divisões"), (r"\bdos cômodos\b", "das divisões"),
    (r"\bum cômodo novo\b", "uma divisão nova"), (r"\bum cômodo\b", "uma divisão"), (r"\bo cômodo\b", "a divisão"),
    (r"\bCômodos\b", "Divisões"),
    # BR "todo mundo" is "toda a gente" in Portugal.
    (r"\bTodo mundo\b", "Toda a gente"), (r"\btodo mundo\b", "toda a gente"),
    (r"\bcômodos\b", "divisões"), (r"\bcômodo\b", "divisão"),
    (r"\bvocê\b", "você"),
]


def main():
    br = json.loads(SRC.read_text(encoding="utf-8"))
    pt = {}
    for k, v in br.items():
        s = v
        for a, b in GENERAL:
            s = re.sub(a, b, s)
        pt[k] = convert(s)
    pt.update(PT_FIXES)
    OUT.write_text(json.dumps(pt, ensure_ascii=False, indent=1, sort_keys=True) + "\n", encoding="utf-8")
    changed = sum(1 for k in br if br[k] != pt.get(k))
    print(f"{len(pt)} lines, {changed} different from Brazilian Portuguese")


if __name__ == "__main__":
    main()
