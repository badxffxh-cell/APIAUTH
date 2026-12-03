using System;

namespace CalculadoraICMSST
{
    static class Testes
    {
        static int falhas = 0, total = 0;

        static void Igual(string nome, decimal esperado, decimal obtido)
        {
            total++;
            if (esperado != obtido) { falhas++; Console.WriteLine("FALHOU  " + nome + ": esperado " + esperado + ", obtido " + obtido); }
            else Console.WriteLine("ok      " + nome + " = " + obtido);
        }

        static void Texto(string nome, string esperado, string obtido)
        {
            total++;
            if (esperado != obtido) { falhas++; Console.WriteLine("FALHOU  " + nome + ": esperado '" + esperado + "', obtido '" + obtido + "'"); }
            else Console.WriteLine("ok      " + nome + " = '" + obtido + "'");
        }

        static decimal Ler(string s, bool dinheiro)
        {
            decimal v;
            if (!Num.TryParse(s, dinheiro, out v)) return -1m;
            return v;
        }

        static int Main()
        {
            Console.WriteLine("== Exemplo da planilha (R$ 2.670,00, MVA 68,5093%, 7% / 17%) ==");
            var p = new Parametros { AliqOperacao = 7m, AliqInternaDestino = 17m, Fcp = 0m, AjustarMva = false };
            var r = Calculo.CalcularItem(new Item { Valor = 2670m, Mva = 68.5093m }, p);
            Igual("Base C. + MVA", 4499.20m, r.BaseST);
            Igual("ICMS-ST devido", 764.86m, r.IcmsSTDevido);
            Igual("ICMS destacado", 186.90m, r.IcmsProprio);
            Igual("ICMS-ST a pagar", 577.96m, r.IcmsSTPagar);
            Igual("Valor total da nota", 3247.96m, r.TotalNota);

            Console.WriteLine("== Alíquota interestadual ==");
            Igual("SP->BA", 7m, Calculo.AliquotaInterestadual("SP", "BA", false, 18m));
            Igual("SP->ES", 7m, Calculo.AliquotaInterestadual("SP", "ES", false, 18m));
            Igual("PR->MT", 7m, Calculo.AliquotaInterestadual("PR", "MT", false, 19.5m));
            Igual("SP->RJ", 12m, Calculo.AliquotaInterestadual("SP", "RJ", false, 18m));
            Igual("MG->RS", 12m, Calculo.AliquotaInterestadual("MG", "RS", false, 18m));
            Igual("BA->SP", 12m, Calculo.AliquotaInterestadual("BA", "SP", false, 20.5m));
            Igual("ES->BA", 12m, Calculo.AliquotaInterestadual("ES", "BA", false, 17m));
            Igual("GO->PE", 12m, Calculo.AliquotaInterestadual("GO", "PE", false, 19m));
            Igual("Importado SP->BA", 4m, Calculo.AliquotaInterestadual("SP", "BA", true, 18m));
            Igual("Dentro de SP", 18m, Calculo.AliquotaInterestadual("SP", "SP", false, 18m));

            Console.WriteLine("== MVA ajustada ==");
            Igual("40% / 7% / 17%", 56.87m, Calculo.MvaAjustada(40m, 7m, 17m));
            Igual("40% / 12% / 18%", 50.24m, Calculo.MvaAjustada(40m, 12m, 18m));
            Igual("50,39% / 7% / 17%", 68.51m, Calculo.MvaAjustada(50.39m, 7m, 17m));
            Igual("interna <= inter: sem ajuste", 40m, Calculo.MvaAjustada(40m, 12m, 12m));

            Console.WriteLine("== Com frete, IPI e FCP (SP -> RJ, 12%, interna 20% + FCP 2%) ==");
            var p2 = new Parametros { AliqOperacao = 12m, AliqInternaDestino = 20m, Fcp = 2m, AjustarMva = true };
            var r2 = Calculo.CalcularItem(new Item { Valor = 1000m, Frete = 100m, Ipi = 50m, Mva = 40m }, p2);
            // MVA aj = 1,4 x 0,88 / 0,80 - 1 = 54%
            Igual("MVA ajustada", 54m, r2.MvaUsada);
            Igual("Base ST (1150 x 1,54)", 1771.00m, r2.BaseST);
            Igual("ICMS próprio (1100 x 12%)", 132.00m, r2.IcmsProprio);
            Igual("ICMS-ST devido", 354.20m, r2.IcmsSTDevido);
            Igual("ICMS-ST a pagar", 222.20m, r2.IcmsSTPagar);
            Igual("FCP-ST", 35.42m, r2.FcpST);
            Igual("Total nota", 1150m + 222.20m + 35.42m, r2.TotalNota);

            Console.WriteLine("== Leitura de números ==");
            Igual("2670", 2670m, Ler("2670", true));
            Igual("2.670,00", 2670m, Ler("2.670,00", true));
            Igual("2,670.00", 2670m, Ler("2,670.00", true));
            Igual("R$ 2.670", 2670m, Ler("R$ 2.670", true));
            Igual("2670,5", 2670.5m, Ler("2670,5", true));
            Igual("1.234.567,89", 1234567.89m, Ler("1.234.567,89", true));
            Igual("vazio", 0m, Ler("", true));
            Igual("R$ -", 0m, Ler("R$ -", true));
            Igual("68,5093% (pct)", 68.5093m, Ler("68,5093%", false));
            Igual("68.5093 (pct)", 68.5093m, Ler("68.5093", false));
            Igual("20,5 (pct)", 20.5m, Ler("20,5", false));
            Igual("abc inválido", -1m, Ler("abc", true));
            Igual("-5 inválido", -1m, Ler("-5", true));

            Console.WriteLine("== Formatação ==");
            Texto("Reais", "R$ 3.247,96", Num.Reais(3247.96m));
            Texto("Pct", "68,5093", Num.Pct(68.5093m));
            Texto("Pct inteiro", "17", Num.Pct(17m));

            Console.WriteLine("== Tabela de estados ==");
            Igual("27 estados", 27m, TabelaEstados.Padrao().Count);

            Console.WriteLine();
            Console.WriteLine(falhas == 0 ? "TODOS OS " + total + " TESTES PASSARAM" : falhas + " DE " + total + " TESTES FALHARAM");
            return falhas == 0 ? 0 : 1;
        }
    }
}
