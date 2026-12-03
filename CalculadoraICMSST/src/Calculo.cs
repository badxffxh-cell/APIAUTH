using System;

namespace CalculadoraICMSST
{
    /// <summary>Um produto (linha da nota).</summary>
    public class Item
    {
        public string Descricao = "";
        public decimal Valor;   // valor total dos produtos da linha (R$)
        public decimal Frete;   // R$
        public decimal Ipi;     // R$
        public decimal Mva;     // % digitada (original ou final, conforme a escolha)
    }

    /// <summary>Alíquotas da operação (todas em %).</summary>
    public class Parametros
    {
        /// <summary>Alíquota interestadual (7%, 12% ou 4%) ou a interna, se for venda dentro do estado.</summary>
        public decimal AliqOperacao;
        /// <summary>Alíquota interna do estado de destino, sem o FCP.</summary>
        public decimal AliqInternaDestino;
        /// <summary>Fundo de Combate à Pobreza cobrado na ST (ex.: RJ 2%). Zero se não houver.</summary>
        public decimal Fcp;
        /// <summary>Se verdadeiro, a MVA digitada é a original e será ajustada.</summary>
        public bool AjustarMva;
    }

    public class ResultadoItem
    {
        public decimal MvaUsada;      // %
        public decimal BaseProprio;   // base do ICMS da própria operação
        public decimal IcmsProprio;   // "ICMS destacado"
        public decimal BaseST;        // "Base C. + MVA"
        public decimal IcmsSTDevido;  // "ICMS-ST devido alíquota de destino"
        public decimal IcmsSTPagar;   // "ICMS-ST a pagar"
        public decimal FcpST;         // FCP retido por ST
        public decimal TotalNota;     // "Valor total da nota fiscal"

        public void Somar(ResultadoItem r)
        {
            BaseProprio += r.BaseProprio;
            IcmsProprio += r.IcmsProprio;
            BaseST += r.BaseST;
            IcmsSTDevido += r.IcmsSTDevido;
            IcmsSTPagar += r.IcmsSTPagar;
            FcpST += r.FcpST;
            TotalNota += r.TotalNota;
        }
    }

    public static class Calculo
    {
        // Resolução do Senado 22/1989: saindo do Sul/Sudeste (menos ES) para N, NE, CO e ES = 7%.
        static readonly string[] SulSudesteSemES = { "SP", "RJ", "MG", "PR", "SC", "RS" };

        public static bool EhSulSudesteSemES(string uf)
        {
            return Array.IndexOf(SulSudesteSemES, uf) >= 0;
        }

        /// <summary>
        /// Alíquota do ICMS próprio (o "ICMS destacado" na nota).
        /// Mesmo estado: alíquota interna. Importado: 4%. Sul/Sudeste (menos ES) -> N/NE/CO/ES: 7%. Demais: 12%.
        /// </summary>
        public static decimal AliquotaInterestadual(string ufOrigem, string ufDestino, bool importado, decimal aliqInternaOrigem)
        {
            if (ufOrigem == ufDestino) return aliqInternaOrigem;
            if (importado) return 4m;
            if (EhSulSudesteSemES(ufOrigem) && !EhSulSudesteSemES(ufDestino)) return 7m;
            return 12m;
        }

        /// <summary>
        /// MVA ajustada = [(1 + MVA original) x (1 - alíq. interestadual) / (1 - alíq. interna destino)] - 1.
        /// Se a alíquota interna não for maior que a interestadual, usa a MVA original.
        /// Resultado em %, com 2 casas.
        /// </summary>
        public static decimal MvaAjustada(decimal mvaOriginal, decimal aliqInter, decimal aliqInterna)
        {
            if (aliqInterna <= aliqInter || aliqInterna >= 100m) return mvaOriginal;
            decimal fator = (1m + mvaOriginal / 100m) * (1m - aliqInter / 100m) / (1m - aliqInterna / 100m);
            return Math.Round((fator - 1m) * 100m, 2, MidpointRounding.AwayFromZero);
        }

        /// <summary>
        /// Mesmo cálculo da planilha:
        /// (Base + Base x MVA) x Alíquota interna - ICMS destacado = ICMS-ST.
        /// </summary>
        public static ResultadoItem CalcularItem(Item it, Parametros p)
        {
            var r = new ResultadoItem();
            r.MvaUsada = p.AjustarMva ? MvaAjustada(it.Mva, p.AliqOperacao, p.AliqInternaDestino) : it.Mva;

            r.BaseProprio = Num.Arred(it.Valor + it.Frete);
            r.IcmsProprio = Num.Arred(r.BaseProprio * p.AliqOperacao / 100m);

            r.BaseST = Num.Arred((it.Valor + it.Frete + it.Ipi) * (1m + r.MvaUsada / 100m));
            r.IcmsSTDevido = Num.Arred(r.BaseST * p.AliqInternaDestino / 100m);
            r.IcmsSTPagar = Math.Max(0m, r.IcmsSTDevido - r.IcmsProprio);
            r.FcpST = Num.Arred(r.BaseST * p.Fcp / 100m);

            r.TotalNota = it.Valor + it.Frete + it.Ipi + r.IcmsSTPagar + r.FcpST;
            return r;
        }
    }
}
