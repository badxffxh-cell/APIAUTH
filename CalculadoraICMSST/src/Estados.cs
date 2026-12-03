using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text;

namespace CalculadoraICMSST
{
    public class Estado
    {
        public string UF;
        public string Nome;
        public string Regiao;            // Norte, Nordeste, Centro-Oeste, Sudeste, Sul
        public decimal AliquotaInterna;  // % (alíquota modal, sem FCP)
        public decimal FCP;              // % Fundo de Combate à Pobreza (0 se não houver)
        public decimal MvaPadrao;        // % última MVA usada para este estado (0 = sem)
        public string Obs = "";

        public override string ToString() { return UF + " - " + Nome; }
        public Estado Clone() { return (Estado)MemberwiseClone(); }
    }

    public static class TabelaEstados
    {
        /// <summary>Alíquotas internas modais vigentes em dezembro de 2026.</summary>
        public static List<Estado> Padrao()
        {
            return new List<Estado>
            {
                E("AC", "Acre", "Norte", 19m, 0m, ""),
                E("AL", "Alagoas", "Nordeste", 20.5m, 0m, "20,5% desde 01/04/2026 (Lei 9.776/2025). Pode haver adicional de fundo de pobreza em produtos específicos."),
                E("AM", "Amazonas", "Norte", 20m, 0m, ""),
                E("AP", "Amapá", "Norte", 18m, 0m, ""),
                E("BA", "Bahia", "Nordeste", 20.5m, 0m, "20,5% desde 02/2024."),
                E("CE", "Ceará", "Nordeste", 20m, 0m, ""),
                E("DF", "Distrito Federal", "Centro-Oeste", 20m, 0m, ""),
                E("ES", "Espírito Santo", "Sudeste", 17m, 0m, "Recebe 7% de quem vende do Sul/Sudeste."),
                E("GO", "Goiás", "Centro-Oeste", 19m, 0m, ""),
                E("MA", "Maranhão", "Nordeste", 23m, 0m, "23% desde 23/02/2025 (maior do país)."),
                E("MG", "Minas Gerais", "Sudeste", 18m, 0m, ""),
                E("MS", "Mato Grosso do Sul", "Centro-Oeste", 17m, 0m, ""),
                E("MT", "Mato Grosso", "Centro-Oeste", 17m, 0m, ""),
                E("PA", "Pará", "Norte", 19m, 0m, ""),
                E("PB", "Paraíba", "Nordeste", 20m, 0m, ""),
                E("PE", "Pernambuco", "Nordeste", 20.5m, 0m, ""),
                E("PI", "Piauí", "Nordeste", 22.5m, 0m, "22,5% desde 01/04/2025."),
                E("PR", "Paraná", "Sul", 19.5m, 0m, "19,5% desde 18/03/2024."),
                E("RJ", "Rio de Janeiro", "Sudeste", 20m, 2m, "20% + 2% de FECP (Fundo de Combate à Pobreza) = 22%."),
                E("RN", "Rio Grande do Norte", "Nordeste", 20m, 0m, "20% desde 03/2025."),
                E("RO", "Rondônia", "Norte", 19.5m, 0m, ""),
                E("RR", "Roraima", "Norte", 20m, 0m, ""),
                E("RS", "Rio Grande do Sul", "Sul", 17m, 0m, ""),
                E("SC", "Santa Catarina", "Sul", 17m, 0m, "17% geral; algumas mercadorias vendidas a contribuintes têm 12%."),
                E("SE", "Sergipe", "Nordeste", 19m, 0m, "Pode haver +1% de FECOEP em produtos específicos."),
                E("SP", "São Paulo", "Sudeste", 18m, 0m, ""),
                E("TO", "Tocantins", "Norte", 20m, 0m, ""),
            };
        }

        static Estado E(string uf, string nome, string regiao, decimal interna, decimal fcp, string obs)
        {
            return new Estado { UF = uf, Nome = nome, Regiao = regiao, AliquotaInterna = interna, FCP = fcp, Obs = obs };
        }

        static string Arquivo { get { return Path.Combine(Configuracao.Pasta, "estados.csv"); } }

        /// <summary>Carrega a tabela padrão e aplica por cima o que o usuário salvou.</summary>
        public static List<Estado> Carregar()
        {
            var lista = Padrao();
            try
            {
                if (!File.Exists(Arquivo)) return lista;
                foreach (string linha in File.ReadAllLines(Arquivo, Encoding.UTF8))
                {
                    string[] p = linha.Split(';');
                    if (p.Length < 4 || p[0].StartsWith("#")) continue;
                    Estado e = lista.Find(x => x.UF == p[0].Trim().ToUpperInvariant());
                    if (e == null) continue;
                    decimal v;
                    if (decimal.TryParse(p[1], NumberStyles.Number, CultureInfo.InvariantCulture, out v)) e.AliquotaInterna = v;
                    if (decimal.TryParse(p[2], NumberStyles.Number, CultureInfo.InvariantCulture, out v)) e.FCP = v;
                    if (decimal.TryParse(p[3], NumberStyles.Number, CultureInfo.InvariantCulture, out v)) e.MvaPadrao = v;
                }
            }
            catch { /* arquivo corrompido: fica com a tabela padrão */ }
            return lista;
        }

        public static void Salvar(List<Estado> lista)
        {
            try
            {
                Directory.CreateDirectory(Configuracao.Pasta);
                var sb = new StringBuilder();
                sb.AppendLine("# UF;AliquotaInterna;FCP;MvaPadrao");
                foreach (var e in lista)
                    sb.AppendLine(string.Join(";", e.UF,
                        e.AliquotaInterna.ToString(CultureInfo.InvariantCulture),
                        e.FCP.ToString(CultureInfo.InvariantCulture),
                        e.MvaPadrao.ToString(CultureInfo.InvariantCulture)));
                File.WriteAllText(Arquivo, sb.ToString(), Encoding.UTF8);
            }
            catch { /* sem permissão de escrita: segue sem salvar */ }
        }
    }

    /// <summary>Lembra as últimas escolhas (origem, destino, tipo de MVA).</summary>
    public class Configuracao
    {
        public string Origem = "SP";
        public string Destino = "ES";
        public bool MvaOriginal = true;
        public bool PrimeiraVez = true;

        public static string Pasta
        {
            get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "CalculadoraICMSST"); }
        }

        static string Arquivo { get { return Path.Combine(Pasta, "config.txt"); } }

        public static Configuracao Carregar()
        {
            var c = new Configuracao();
            try
            {
                if (!File.Exists(Arquivo)) return c;
                c.PrimeiraVez = false;
                foreach (string linha in File.ReadAllLines(Arquivo, Encoding.UTF8))
                {
                    int i = linha.IndexOf('=');
                    if (i <= 0) continue;
                    string k = linha.Substring(0, i).Trim(), v = linha.Substring(i + 1).Trim();
                    if (k == "origem") c.Origem = v;
                    else if (k == "destino") c.Destino = v;
                    else if (k == "mva") c.MvaOriginal = v != "final";
                }
            }
            catch { }
            return c;
        }

        public void Salvar()
        {
            try
            {
                Directory.CreateDirectory(Pasta);
                File.WriteAllText(Arquivo,
                    "origem=" + Origem + "\r\ndestino=" + Destino + "\r\nmva=" + (MvaOriginal ? "original" : "final") + "\r\n",
                    Encoding.UTF8);
            }
            catch { }
        }
    }
}
