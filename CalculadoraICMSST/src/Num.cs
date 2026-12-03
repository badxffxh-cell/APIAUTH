using System;
using System.Globalization;
using System.Text;

namespace CalculadoraICMSST
{
    /// <summary>Leitura e formatação de números no padrão brasileiro (1.234,56).</summary>
    public static class Num
    {
        public static readonly CultureInfo BR = CriarCultura();

        static CultureInfo CriarCultura()
        {
            var c = (CultureInfo)CultureInfo.InvariantCulture.Clone();
            c.NumberFormat.NumberDecimalSeparator = ",";
            c.NumberFormat.NumberGroupSeparator = ".";
            return c;
        }

        /// <summary>2670 -> "2.670,00"</summary>
        public static string Dinheiro(decimal v) { return v.ToString("#,##0.00", BR); }

        /// <summary>2670 -> "R$ 2.670,00"</summary>
        public static string Reais(decimal v) { return "R$ " + Dinheiro(v); }

        /// <summary>20.5 -> "20,5" (sem o símbolo %)</summary>
        public static string Pct(decimal v) { return v.ToString("#,##0.####", BR); }

        /// <summary>20.5 -> "20,5%"</summary>
        public static string PctS(decimal v) { return Pct(v) + "%"; }

        /// <summary>Arredonda para centavos (0,005 sobe).</summary>
        public static decimal Arred(decimal v) { return Math.Round(v, 2, MidpointRounding.AwayFromZero); }

        /// <summary>
        /// Lê números digitados de qualquer jeito: "2670", "2670,50", "2.670,50", "2,670.50", "R$ 2.670,50", "68,5093%".
        /// Campo vazio ou "-" vale zero. Números negativos ou com letras são recusados.
        /// </summary>
        /// <param name="dinheiro">
        /// Em valores em R$, "2.670" (um separador seguido de 3 dígitos) é lido como dois mil seiscentos e setenta.
        /// Em porcentagens, o separador único é sempre a vírgula/ponto decimal.
        /// </param>
        public static bool TryParse(string texto, bool dinheiro, out decimal valor)
        {
            valor = 0m;
            if (texto == null) return true;
            string s = texto.Replace("R$", "").Replace("r$", "").Replace("%", "")
                            .Replace(" ", "").Replace(" ", "").Trim();
            if (s.Length == 0 || s == "-") return true;

            int iPonto = s.LastIndexOf('.');
            int iVirgula = s.LastIndexOf(',');
            char decimalSep = '\0';

            if (iPonto >= 0 && iVirgula >= 0)
            {
                // Os dois aparecem: o último é o separador decimal.
                decimalSep = iPonto > iVirgula ? '.' : ',';
            }
            else if (iPonto >= 0 || iVirgula >= 0)
            {
                char sep = iPonto >= 0 ? '.' : ',';
                int ocorrencias = 0;
                foreach (char ch in s) if (ch == sep) ocorrencias++;
                int digitosDepois = s.Length - s.LastIndexOf(sep) - 1;

                if (ocorrencias > 1) decimalSep = '\0';                 // 1.234.567
                else if (dinheiro && digitosDepois == 3) decimalSep = '\0'; // 2.670 = 2670
                else decimalSep = sep;                                   // 2670,5 / 68.5093
            }

            var sb = new StringBuilder();
            foreach (char ch in s)
            {
                if (ch >= '0' && ch <= '9') sb.Append(ch);
                else if (ch == decimalSep) sb.Append('.');
                else if (ch == '.' || ch == ',') { /* separador de milhar: ignora */ }
                else return false;
            }
            string limpo = sb.ToString();
            if (limpo.Length == 0 || limpo == ".") return false;

            return decimal.TryParse(limpo, NumberStyles.AllowDecimalPoint, CultureInfo.InvariantCulture, out valor);
        }
    }
}
