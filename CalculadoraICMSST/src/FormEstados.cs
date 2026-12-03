using System;
using System.Collections.Generic;
using System.Drawing;
using System.Windows.Forms;

namespace CalculadoraICMSST
{
    /// <summary>Tela para conferir e alterar a alíquota interna, o FCP e a MVA padrão de cada estado.</summary>
    public class FormEstados : Form
    {
        public List<Estado> Resultado;
        readonly List<Estado> trabalho = new List<Estado>();
        readonly DataGridView grid;

        const int cUF = 0, cNome = 1, cRegiao = 2, cInterna = 3, cFcp = 4, cMva = 5, cObs = 6;

        public FormEstados(List<Estado> atuais)
        {
            foreach (var e in atuais) trabalho.Add(e.Clone());

            SuspendLayout();
            Text = "Tabela de estados – alíquotas e MVA";
            Font = FormPrincipal.FonteNormal;
            BackColor = Color.White;
            StartPosition = FormStartPosition.CenterParent;
            ClientSize = new Size(1040, 680);
            MinimumSize = new Size(800, 500);
            ShowInTaskbar = false;
            MinimizeBox = false;

            var topo = new Label
            {
                Dock = DockStyle.Top, AutoSize = false, Height = 62, Padding = new Padding(12, 8, 12, 4),
                Text = "Estas são as alíquotas internas de cada estado (dezembro/2026). Só altere se a lei do estado mudar ou se o contador pedir.\n" +
                       "\"MVA padrão\" é a MVA que aparece sozinha quando você escolhe o estado de destino. Ela é salva toda vez que você digita uma MVA na tela principal."
            };

            grid = new DataGridView
            {
                Dock = DockStyle.Fill, AllowUserToAddRows = false, AllowUserToDeleteRows = false, AllowUserToResizeRows = false,
                RowHeadersVisible = false, AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                AutoSizeRowsMode = DataGridViewAutoSizeRowsMode.AllCellsExceptHeaders,
                SelectionMode = DataGridViewSelectionMode.CellSelect, MultiSelect = false,
                BackgroundColor = Color.White, EnableHeadersVisualStyles = false,
                ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.AutoSize,
                EditMode = DataGridViewEditMode.EditOnKeystrokeOrF2, GridColor = Color.FromArgb(205, 205, 205)
            };
            grid.ColumnHeadersDefaultCellStyle = new DataGridViewCellStyle
            {
                BackColor = FormPrincipal.CorEscura, ForeColor = Color.White,
                SelectionBackColor = FormPrincipal.CorEscura, SelectionForeColor = Color.White,
                Font = new Font("Segoe UI", 9F, FontStyle.Bold), WrapMode = DataGridViewTriState.True,
                Alignment = DataGridViewContentAlignment.MiddleCenter, Padding = new Padding(2, 4, 2, 4)
            };
            grid.DefaultCellStyle = new DataGridViewCellStyle
            {
                Font = FormPrincipal.FonteNormal, BackColor = Color.White, ForeColor = Color.Black, Padding = new Padding(3, 1, 3, 1),
                SelectionBackColor = Color.FromArgb(200, 225, 255), SelectionForeColor = Color.Black
            };

            grid.RowTemplate.Height = 26;

            Coluna("UF", 40, false, DataGridViewContentAlignment.MiddleCenter);
            Coluna("Estado", 140, false, DataGridViewContentAlignment.MiddleLeft);
            Coluna("Região", 90, false, DataGridViewContentAlignment.MiddleLeft);
            Coluna("Alíquota interna (%)", 85, true, DataGridViewContentAlignment.MiddleRight);
            Coluna("FCP (%)", 65, true, DataGridViewContentAlignment.MiddleRight);
            Coluna("MVA padrão (%)", 85, true, DataGridViewContentAlignment.MiddleRight);
            Coluna("Observação", 300, false, DataGridViewContentAlignment.MiddleLeft);
            grid.Columns[cObs].DefaultCellStyle.WrapMode = DataGridViewTriState.True;
            grid.Columns[cObs].DefaultCellStyle.Font = new Font("Segoe UI", 8.75F);
            grid.Columns[cObs].DefaultCellStyle.ForeColor = FormPrincipal.CorSuave;

            foreach (var e in trabalho)
                grid.Rows.Add(e.UF, e.Nome, e.Regiao, Num.Pct(e.AliquotaInterna), Num.Pct(e.FCP),
                              e.MvaPadrao > 0 ? Num.Pct(e.MvaPadrao) : "", e.Obs);

            grid.CellEndEdit += (s, e) =>
            {
                var cel = grid.Rows[e.RowIndex].Cells[e.ColumnIndex];
                decimal v;
                if (Num.TryParse(Convert.ToString(cel.Value), false, out v))
                {
                    cel.Value = (e.ColumnIndex == cMva && v == 0) ? "" : Num.Pct(v);
                    cel.Style.BackColor = Color.Empty;
                }
                else cel.Style.BackColor = FormPrincipal.CorErro;
            };

            var botoes = new FlowLayoutPanel
            {
                Dock = DockStyle.Bottom, AutoSize = true, FlowDirection = FlowDirection.RightToLeft,
                Padding = new Padding(10, 8, 10, 8), BackColor = FormPrincipal.CorCinza
            };
            var salvar = new Button { Text = "Salvar", AutoSize = true, Padding = new Padding(14, 2, 14, 2), Margin = new Padding(8, 0, 0, 0), Font = new Font("Segoe UI", 9.75F, FontStyle.Bold) };
            var cancelar = new Button { Text = "Cancelar", AutoSize = true, Padding = new Padding(10, 2, 10, 2), Margin = new Padding(8, 0, 0, 0), DialogResult = DialogResult.Cancel };
            var restaurar = new Button { Text = "Voltar alíquotas ao padrão de 2026", AutoSize = true, Padding = new Padding(8, 2, 8, 2), Margin = new Padding(8, 0, 0, 0) };
            salvar.Click += (s, e) => Salvar();
            restaurar.Click += (s, e) => Restaurar();
            botoes.Controls.Add(salvar);
            botoes.Controls.Add(cancelar);
            botoes.Controls.Add(restaurar);

            Controls.Add(grid);
            Controls.Add(botoes);
            Controls.Add(topo);
            AcceptButton = null;
            CancelButton = cancelar;

            AutoScaleDimensions = new SizeF(96F, 96F);
            AutoScaleMode = AutoScaleMode.Dpi;
            ResumeLayout(false);
            PerformLayout();
        }

        void Coluna(string titulo, int peso, bool editavel, DataGridViewContentAlignment alinhamento)
        {
            var c = new DataGridViewTextBoxColumn
            {
                HeaderText = titulo, FillWeight = peso, ReadOnly = !editavel,
                SortMode = DataGridViewColumnSortMode.NotSortable, MinimumWidth = 40
            };
            c.DefaultCellStyle.Alignment = alinhamento;
            if (editavel)
            {
                c.HeaderCell.Style.BackColor = FormPrincipal.CorAmarela;
                c.HeaderCell.Style.ForeColor = Color.Black;
                c.HeaderCell.Style.SelectionBackColor = FormPrincipal.CorAmarela;
                c.HeaderCell.Style.SelectionForeColor = Color.Black;
            }
            else c.DefaultCellStyle.BackColor = FormPrincipal.CorCinza;
            grid.Columns.Add(c);
        }

        void Restaurar()
        {
            if (MessageBox.Show(this, "Voltar a alíquota interna e o FCP de todos os estados para a tabela de 2026?\n(As MVAs que você digitou não são apagadas.)",
                    "Tabela de estados", MessageBoxButtons.YesNo, MessageBoxIcon.Question) != DialogResult.Yes) return;
            var padrao = TabelaEstados.Padrao();
            for (int i = 0; i < grid.Rows.Count; i++)
            {
                var p = padrao.Find(x => x.UF == Convert.ToString(grid.Rows[i].Cells[cUF].Value));
                if (p == null) continue;
                grid.Rows[i].Cells[cInterna].Value = Num.Pct(p.AliquotaInterna);
                grid.Rows[i].Cells[cFcp].Value = Num.Pct(p.FCP);
                grid.Rows[i].Cells[cInterna].Style.BackColor = Color.Empty;
                grid.Rows[i].Cells[cFcp].Style.BackColor = Color.Empty;
            }
        }

        void Salvar()
        {
            if (grid.IsCurrentCellInEditMode) grid.EndEdit();
            for (int i = 0; i < grid.Rows.Count; i++)
            {
                var r = grid.Rows[i];
                var e = trabalho[i];
                decimal interna, fcp, mva;
                bool ok = Num.TryParse(Convert.ToString(r.Cells[cInterna].Value), false, out interna)
                       & Num.TryParse(Convert.ToString(r.Cells[cFcp].Value), false, out fcp)
                       & Num.TryParse(Convert.ToString(r.Cells[cMva].Value), false, out mva);
                if (!ok || interna <= 0m || interna >= 100m || fcp >= 100m)
                {
                    grid.CurrentCell = r.Cells[cInterna];
                    MessageBox.Show(this, "Confira os números de " + e.Nome + ".\nUse só números, por exemplo: 20,5",
                        "Tabela de estados", MessageBoxButtons.OK, MessageBoxIcon.Warning);
                    return;
                }
                e.AliquotaInterna = interna;
                e.FCP = fcp;
                e.MvaPadrao = mva;
            }
            Resultado = trabalho;
            DialogResult = DialogResult.OK;
            Close();
        }
    }
}
