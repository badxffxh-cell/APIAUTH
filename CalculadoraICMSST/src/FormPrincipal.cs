using System;
using System.Collections.Generic;
using System.Drawing;
using System.Text;
using System.Windows.Forms;

namespace CalculadoraICMSST
{
    public class FormPrincipal : Form
    {
        internal static readonly Color CorEscura = Color.FromArgb(34, 34, 34);
        internal static readonly Color CorAmarela = Color.FromArgb(255, 212, 59);
        internal static readonly Color CorAmarelaClara = Color.FromArgb(255, 243, 191);
        internal static readonly Color CorCinza = Color.FromArgb(243, 243, 243);
        internal static readonly Color CorSuave = Color.FromArgb(90, 90, 90);
        internal static readonly Color CorErro = Color.FromArgb(255, 210, 210);
        internal static readonly Font FonteNormal = new Font("Segoe UI", 9.75F);
        static readonly Font FonteGrupo = new Font("Segoe UI", 10.5F, FontStyle.Bold);
        static readonly Font FonteCampo = new Font("Segoe UI", 11F);

        // Colunas da tabela de produtos
        const int cDesc = 0, cValor = 1, cFrete = 2, cIpi = 3, cMva = 4, cMvaUsada = 5,
                  cBase = 6, cDevido = 7, cDestacado = 8, cPagar = 9, cFcp = 10, cTotal = 11;

        List<Estado> estados;
        readonly Configuracao config;
        bool carregando = true;
        Estado destinoAnterior;

        ComboBox cbOrigem, cbDestino;
        CheckBox chkImportado;
        TextBox txtInter, txtInterna, txtFcp;
        Label lblInterTitulo, lblInfo, lblComo;
        RadioButton rbMvaOriginal, rbMvaFinal;
        DataGridView grid;
        Label valBase, valDevido, valDestacado, valPagar, valFcp, valTotal;
        Label capDevido, capDestacado;
        Control cardFcp;
        readonly ToolTip dica = new ToolTip { AutoPopDelay = 20000, InitialDelay = 300 };

        public FormPrincipal()
        {
            estados = TabelaEstados.Carregar();
            config = Configuracao.Carregar();

            SuspendLayout();
            Text = "Calculadora ICMS-ST";
            Font = FonteNormal;
            BackColor = Color.White;
            StartPosition = FormStartPosition.CenterScreen;
            ClientSize = new Size(1240, 760);
            MinimumSize = new Size(1000, 660);
            try { Icon = Icon.ExtractAssociatedIcon(Application.ExecutablePath); } catch { }

            // Área central: grupos empilhados com Dock (o mais estável em qualquer zoom de tela).
            var meio = new Panel { Dock = DockStyle.Fill, Padding = new Padding(12, 10, 12, 8), BackColor = Color.White };
            meio.Controls.Add(CriarProdutos());                                    // Fill
            meio.Controls.Add(new Panel { Dock = DockStyle.Top, Height = 8 });      // espaço
            meio.Controls.Add(CriarOperacao());                                    // Top
            meio.Controls.Add(new Panel { Dock = DockStyle.Bottom, Height = 8 });   // espaço
            meio.Controls.Add(CriarResultado());                                   // Bottom

            // O que é adicionado por último fica mais "por fora" no Dock.
            Controls.Add(meio);
            Controls.Add(CriarRodape());
            Controls.Add(new Panel { Dock = DockStyle.Top, Height = 4, BackColor = CorAmarela });
            Controls.Add(CriarCabecalho());

            AutoScaleDimensions = new SizeF(96F, 96F);
            AutoScaleMode = AutoScaleMode.Dpi;
            ResumeLayout(false);
            PerformLayout();

            PreencherCombos(config.Origem, config.Destino);
            destinoAnterior = Destino;
            rbMvaOriginal.Checked = config.MvaOriginal;
            rbMvaFinal.Checked = !config.MvaOriginal;
            AdicionarLinha();

            carregando = false;
            AtualizarTituloMva();
            AtualizarAliquotas();

            Load += (s, e) =>
            {
                var area = Screen.FromControl(this).WorkingArea;
                if (Width > area.Width || Height > area.Height) WindowState = FormWindowState.Maximized;
            };
            Shown += (s, e) =>
            {
                if (config.PrimeiraVez)
                    MessageBox.Show(this,
                        "Bem-vindo!\n\nAntes de começar, escolha em \"Estado de origem\" o estado de onde a sua empresa emite a nota. " +
                        "O programa guarda essa escolha para as próximas vezes.\n\n" +
                        "Depois é só escolher o estado do cliente, digitar o valor dos produtos e a MVA.",
                        "Calculadora ICMS-ST", MessageBoxButtons.OK, MessageBoxIcon.Information);
                IrParaValor(0);
            };
            FormClosing += (s, e) => SalvarConfig();
        }

        Estado Origem { get { return cbOrigem.SelectedItem as Estado; } }
        Estado Destino { get { return cbDestino.SelectedItem as Estado; } }

        // ------------------------------------------------------------------ montagem da tela
        // Posições em pixels para tela com zoom 100%; o Windows aumenta tudo junto quando o zoom é maior.

        static Label Rotulo(Control pai, string texto, int x, int y)
        {
            var l = new Label { Text = texto, AutoSize = true, Location = new Point(x, y), ForeColor = CorSuave };
            pai.Controls.Add(l);
            return l;
        }

        /// <summary>Grupo com título em negrito e um painel interno com a fonte normal.</summary>
        static Panel NovoGrupo(string titulo, DockStyle dock, int altura, out GroupBox grupo)
        {
            grupo = new GroupBox
            {
                Text = titulo, Dock = dock, Height = altura, Font = FonteGrupo, ForeColor = CorEscura,
                Padding = new Padding(8, 4, 8, 6)
            };
            var p = new Panel { Dock = DockStyle.Fill, Font = FonteNormal, ForeColor = Color.Black };
            grupo.Controls.Add(p);
            return p;
        }

        Control CriarCabecalho()
        {
            var p = new Panel { Dock = DockStyle.Top, Height = 62, BackColor = CorEscura };
            var botoes = new FlowLayoutPanel
            {
                Dock = DockStyle.Right, Width = 330, FlowDirection = FlowDirection.RightToLeft,
                WrapContents = false, Padding = new Padding(0, 15, 12, 0), BackColor = CorEscura
            };
            botoes.Controls.Add(BotaoCabecalho("Como é calculado?", MostrarAjuda));
            botoes.Controls.Add(BotaoCabecalho("Tabela de estados", AbrirTabela));
            p.Controls.Add(botoes);
            p.Controls.Add(new Label
            {
                Text = "Calculadora ICMS-ST", Font = new Font("Segoe UI", 17F, FontStyle.Bold),
                ForeColor = Color.White, AutoSize = true, Location = new Point(12, 3)
            });
            p.Controls.Add(new Label
            {
                Text = "Substituição tributária nas vendas para outros estados  •  alíquotas dos 27 estados já cadastradas",
                ForeColor = Color.FromArgb(205, 205, 205), AutoSize = true, Location = new Point(15, 37)
            });
            return p;
        }

        Button BotaoCabecalho(string texto, Action acao)
        {
            var b = new Button
            {
                Text = texto, AutoSize = true, FlatStyle = FlatStyle.Flat, ForeColor = Color.White,
                BackColor = Color.FromArgb(60, 60, 60), Padding = new Padding(6, 1, 6, 1),
                Margin = new Padding(8, 0, 0, 0), Cursor = Cursors.Hand
            };
            b.FlatAppearance.BorderColor = CorAmarela;
            b.Click += (s, e) => acao();
            return b;
        }

        static Button Botao(string texto, EventHandler acao, bool principal)
        {
            var b = new Button
            {
                Text = texto, AutoSize = true, Padding = new Padding(8, 1, 8, 1), Margin = new Padding(0, 0, 8, 0),
                Cursor = Cursors.Hand, UseVisualStyleBackColor = !principal
            };
            if (principal)
            {
                b.FlatStyle = FlatStyle.Flat;
                b.BackColor = CorAmarela;
                b.ForeColor = Color.Black;
                b.FlatAppearance.BorderColor = Color.FromArgb(200, 160, 0);
                b.Font = new Font("Segoe UI", 9.75F, FontStyle.Bold);
            }
            b.Click += acao;
            return b;
        }

        static ComboBox Combo(int x, int y)
        {
            return new ComboBox
            {
                DropDownStyle = ComboBoxStyle.DropDownList, Location = new Point(x, y), Width = 250,
                Font = FonteCampo, MaxDropDownItems = 27, IntegralHeight = false, DropDownHeight = 560
            };
        }

        static TextBox CaixaPct(int x, int y)
        {
            return new TextBox { Location = new Point(x, y), Width = 90, TextAlign = HorizontalAlignment.Right, Font = FonteCampo };
        }

        Control CriarOperacao()
        {
            GroupBox g;
            var p = NovoGrupo("1. Dados da venda", DockStyle.Top, 200, out g);

            // Linha 1: estados
            Rotulo(p, "Estado de origem (de onde sai a nota)", 2, 0);
            cbOrigem = Combo(2, 19);
            p.Controls.Add(cbOrigem);
            p.Controls.Add(new Label
            {
                Text = "→", AutoSize = true, Location = new Point(258, 15),
                Font = new Font("Segoe UI", 16F, FontStyle.Bold), ForeColor = CorSuave
            });
            Rotulo(p, "Estado de destino (do cliente)", 292, 0);
            cbDestino = Combo(292, 19);
            p.Controls.Add(cbDestino);
            chkImportado = new CheckBox { Text = "Mercadoria importada (alíquota de 4%)", AutoSize = true, Location = new Point(566, 23) };
            p.Controls.Add(chkImportado);

            // Linha 2: alíquotas e tipo de MVA
            lblInterTitulo = Rotulo(p, "Alíquota interestadual (%)", 2, 58);
            txtInter = CaixaPct(2, 77);
            Rotulo(p, "Alíquota interna do destino (%)", 190, 58);
            txtInterna = CaixaPct(190, 77);
            Rotulo(p, "FCP do destino (%)", 400, 58);
            txtFcp = CaixaPct(400, 77);
            p.Controls.Add(txtInter);
            p.Controls.Add(txtInterna);
            p.Controls.Add(txtFcp);

            Rotulo(p, "A MVA que eu digito é:", 566, 56);
            rbMvaOriginal = new RadioButton { Text = "a ORIGINAL (o programa calcula a MVA ajustada)", AutoSize = true, Location = new Point(566, 75) };
            rbMvaFinal = new RadioButton { Text = "a FINAL, já ajustada (usar do jeito que eu digitar)", AutoSize = true, Location = new Point(566, 97) };
            p.Controls.Add(rbMvaOriginal);
            p.Controls.Add(rbMvaFinal);

            // Linha 3: explicação da operação
            lblInfo = new Label
            {
                Dock = DockStyle.Bottom, Height = 42, Padding = new Padding(8, 0, 8, 0),
                TextAlign = ContentAlignment.MiddleLeft, AutoEllipsis = true,
                ForeColor = Color.FromArgb(25, 60, 115), BackColor = Color.FromArgb(234, 242, 255)
            };
            p.Controls.Add(lblInfo);

            dica.SetToolTip(txtInter, "Preenchida sozinha pelo estado de origem e destino.\n7%: do Sul/Sudeste (menos ES) para N, NE, CO e ES.\n12%: demais vendas entre estados.\n4%: importados.");
            dica.SetToolTip(txtInterna, "Alíquota interna do estado do cliente (Tabela de estados).\nPode mudar aqui só para este cálculo.");
            dica.SetToolTip(txtFcp, "Fundo de Combate à Pobreza cobrado junto com a ST (ex.: RJ 2%).\nDeixe 0 se o estado não cobra para o seu produto.");

            cbOrigem.SelectedIndexChanged += (s, e) => { if (!carregando) AtualizarAliquotas(); };
            cbDestino.SelectedIndexChanged += (s, e) => { if (!carregando) DestinoMudou(); };
            chkImportado.CheckedChanged += (s, e) => { if (!carregando) AtualizarAliquotas(); };
            rbMvaOriginal.CheckedChanged += (s, e) => { if (!carregando) { AtualizarTituloMva(); Recalcular(); } };
            txtInter.TextChanged += (s, e) => Recalcular();
            txtInterna.TextChanged += (s, e) => Recalcular();
            txtFcp.TextChanged += (s, e) => Recalcular();
            return g;
        }

        Control CriarProdutos()
        {
            GroupBox g;
            var p = NovoGrupo("2. Produtos da nota", DockStyle.Fill, 200, out g);

            var barra = new FlowLayoutPanel { Dock = DockStyle.Top, Height = 36, WrapContents = false, Padding = new Padding(0, 0, 0, 0) };
            barra.Controls.Add(Botao("+ Adicionar produto", (s, e) => AdicionarLinha(), false));
            barra.Controls.Add(Botao("Remover produto", (s, e) => RemoverLinha(), false));
            barra.Controls.Add(Botao("Limpar tudo", (s, e) => LimparTudo(), false));
            barra.Controls.Add(new Label
            {
                Text = "Clique numa célula AMARELA e digite. As colunas cinza são calculadas sozinhas.",
                AutoSize = true, ForeColor = CorSuave, Margin = new Padding(8, 6, 0, 0)
            });

            grid = CriarGrade();
            p.Controls.Add(grid);   // Fill
            p.Controls.Add(barra);  // Top
            return g;
        }

        DataGridView CriarGrade()
        {
            var g = new DataGridView
            {
                Dock = DockStyle.Fill, AllowUserToAddRows = false, AllowUserToDeleteRows = false,
                AllowUserToResizeRows = false, AllowUserToOrderColumns = false, RowHeadersVisible = false,
                AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
                AutoSizeRowsMode = DataGridViewAutoSizeRowsMode.AllCellsExceptHeaders,
                SelectionMode = DataGridViewSelectionMode.CellSelect, MultiSelect = false,
                BackgroundColor = Color.White, BorderStyle = BorderStyle.FixedSingle,
                EnableHeadersVisualStyles = false,
                ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.AutoSize,
                EditMode = DataGridViewEditMode.EditOnKeystrokeOrF2,
                GridColor = Color.FromArgb(205, 205, 205), StandardTab = false
            };
            g.ColumnHeadersDefaultCellStyle = new DataGridViewCellStyle
            {
                BackColor = CorEscura, ForeColor = Color.White, SelectionBackColor = CorEscura, SelectionForeColor = Color.White,
                Font = new Font("Segoe UI", 9F, FontStyle.Bold), WrapMode = DataGridViewTriState.True,
                Alignment = DataGridViewContentAlignment.MiddleCenter, Padding = new Padding(2, 5, 2, 5)
            };
            g.DefaultCellStyle = new DataGridViewCellStyle
            {
                Font = FonteCampo, BackColor = Color.White, ForeColor = Color.Black,
                SelectionBackColor = Color.FromArgb(200, 225, 255), SelectionForeColor = Color.Black,
                Padding = new Padding(3, 2, 3, 2), Alignment = DataGridViewContentAlignment.MiddleRight
            };
            g.RowTemplate.Height = 32;

            Coluna(g, "Descrição (opcional)", 150, true);
            Coluna(g, "Valor dos produtos (R$)", 120, true);
            Coluna(g, "Frete (R$)", 80, true);
            Coluna(g, "IPI (R$)", 70, true);
            Coluna(g, "MVA (%)", 90, true);
            Coluna(g, "MVA ajustada (%)", 85, false);
            Coluna(g, "Base C. + MVA (R$)", 110, false);
            Coluna(g, "ICMS-ST devido (R$)", 105, false);
            Coluna(g, "ICMS destacado (R$)", 100, false);
            Coluna(g, "ICMS-ST a pagar (R$)", 110, false);
            Coluna(g, "FCP-ST (R$)", 85, false);
            Coluna(g, "Total na nota (R$)", 115, false);

            g.Columns[cDesc].DefaultCellStyle.Alignment = DataGridViewContentAlignment.MiddleLeft;
            var destaque = g.Columns[cPagar].DefaultCellStyle;
            destaque.BackColor = CorAmarelaClara;
            destaque.Font = new Font("Segoe UI", 11F, FontStyle.Bold);
            g.Columns[cTotal].DefaultCellStyle.Font = new Font("Segoe UI", 11F, FontStyle.Bold);

            g.EditingControlShowing += (s, e) =>
            {
                var tb = e.Control as TextBox;
                if (tb == null) return;
                tb.TextChanged -= EdicaoMudou;
                tb.TextChanged += EdicaoMudou;
            };
            g.CellEndEdit += (s, e) => CelulaEditada(e.RowIndex, e.ColumnIndex);
            g.DataError += (s, e) => { e.ThrowException = false; };
            g.KeyDown += (s, e) =>
            {
                if (e.KeyCode == Keys.Delete && g.CurrentCell != null && !g.CurrentCell.ReadOnly && !g.IsCurrentCellInEditMode)
                {
                    g.CurrentCell.Value = "";
                    if (g.CurrentCell.ColumnIndex == cMva) LembrarMva(0m);
                    Recalcular();
                    e.Handled = true;
                }
            };
            return g;
        }

        static void Coluna(DataGridView g, string titulo, int peso, bool editavel)
        {
            var c = new DataGridViewTextBoxColumn
            {
                HeaderText = titulo, FillWeight = peso, ReadOnly = !editavel, MinimumWidth = 50,
                SortMode = DataGridViewColumnSortMode.NotSortable
            };
            if (editavel)
            {
                c.HeaderCell.Style.BackColor = CorAmarela;
                c.HeaderCell.Style.ForeColor = Color.Black;
                c.HeaderCell.Style.SelectionBackColor = CorAmarela;
                c.HeaderCell.Style.SelectionForeColor = Color.Black;
            }
            else
            {
                c.DefaultCellStyle.BackColor = CorCinza;
            }
            g.Columns.Add(c);
        }

        Control CriarResultado()
        {
            GroupBox g;
            var p = NovoGrupo("3. Resultado", DockStyle.Bottom, 162, out g);

            // Linha dos cartões: o total da nota fica sempre visível à direita.
            var linhaCards = new Panel { Dock = DockStyle.Top, Height = 68 };
            Label cap;
            var cardTotal = Card("VALOR TOTAL DA NOTA FISCAL", 220, 2, out valTotal, out cap);
            cardTotal.Dock = DockStyle.Right;
            var fluxo = new FlowLayoutPanel { Dock = DockStyle.Fill, WrapContents = false };
            fluxo.Controls.Add(Card("Base C. + MVA", 158, 0, out valBase, out cap));
            fluxo.Controls.Add(Card("ICMS-ST devido", 158, 0, out valDevido, out capDevido));
            fluxo.Controls.Add(Card("(−) ICMS destacado", 158, 0, out valDestacado, out capDestacado));
            fluxo.Controls.Add(Card("(=) ICMS-ST A PAGAR", 178, 1, out valPagar, out cap));
            cardFcp = Card("(+) FCP-ST", 150, 0, out valFcp, out cap);
            fluxo.Controls.Add(cardFcp);
            linhaCards.Controls.Add(fluxo);      // Fill
            linhaCards.Controls.Add(cardTotal);  // Right

            // Linha de baixo: a conta por extenso + botão de copiar
            var baixo = new Panel { Dock = DockStyle.Fill, Padding = new Padding(0, 6, 0, 0) };
            var copiar = Botao("Copiar resumo", (s, e) => CopiarResumo(), true);
            copiar.AutoSize = false;
            copiar.Location = new Point(0, 8);
            copiar.Size = new Size(170, 36);
            var caixaCopiar = new Panel { Dock = DockStyle.Right, Width = 170 };
            caixaCopiar.Controls.Add(copiar);
            dica.SetToolTip(copiar, "Copia o cálculo para colar no WhatsApp, e-mail ou na nota.");
            lblComo = new Label { Dock = DockStyle.Fill, TextAlign = ContentAlignment.MiddleLeft, ForeColor = CorSuave, AutoEllipsis = true };
            baixo.Controls.Add(lblComo);  // Fill
            baixo.Controls.Add(new Panel { Dock = DockStyle.Right, Width = 10 });
            baixo.Controls.Add(caixaCopiar); // Right

            p.Controls.Add(baixo);        // Fill
            p.Controls.Add(linhaCards);   // Top
            return g;
        }

        /// <summary>estilo: 0 = normal, 1 = amarelo (ST a pagar), 2 = escuro (total da nota)</summary>
        static Control Card(string titulo, int largura, int estilo, out Label valor, out Label cap)
        {
            var c = new Panel
            {
                Size = new Size(largura, 66), Margin = new Padding(0, 0, 8, 0),
                BackColor = estilo == 1 ? CorAmarela : estilo == 2 ? CorEscura : CorCinza
            };
            cap = new Label
            {
                Text = titulo, AutoSize = true, Location = new Point(8, 6),
                Font = new Font("Segoe UI", 9F, estilo == 0 ? FontStyle.Regular : FontStyle.Bold),
                ForeColor = estilo == 2 ? Color.FromArgb(220, 220, 220) : estilo == 1 ? Color.Black : CorSuave
            };
            valor = new Label
            {
                Text = "R$ 0,00", AutoSize = true, Location = new Point(6, 26),
                Font = new Font("Segoe UI", estilo == 0 ? 14F : 16F, FontStyle.Bold),
                ForeColor = estilo == 2 ? CorAmarela : CorEscura
            };
            c.Controls.Add(cap);
            c.Controls.Add(valor);
            return c;
        }

        Control CriarRodape()
        {
            return new Label
            {
                Dock = DockStyle.Bottom, Height = 26, Padding = new Padding(14, 0, 0, 0),
                TextAlign = ContentAlignment.MiddleLeft, ForeColor = CorSuave, BackColor = CorCinza,
                Font = new Font("Segoe UI", 8.75F), AutoEllipsis = true,
                Text = "Alíquotas internas dos estados: tabela de dezembro/2026 (pode ser alterada em \"Tabela de estados\"). " +
                       "Confirme com o contador se o produto (NCM) tem ST no estado do cliente e qual é a MVA."
            };
        }

        // ------------------------------------------------------------------ comportamento

        void PreencherCombos(string ufOrigem, string ufDestino)
        {
            cbOrigem.Items.Clear();
            cbDestino.Items.Clear();
            foreach (var e in estados) { cbOrigem.Items.Add(e); cbDestino.Items.Add(e); }
            cbOrigem.SelectedIndex = Math.Max(0, estados.FindIndex(x => x.UF == ufOrigem));
            cbDestino.SelectedIndex = Math.Max(0, estados.FindIndex(x => x.UF == ufDestino));
        }

        void AtualizarAliquotas()
        {
            var o = Origem;
            var d = Destino;
            if (o == null || d == null) return;
            bool mesmoEstado = o.UF == d.UF;

            carregando = true;
            txtInter.Text = Num.Pct(Calculo.AliquotaInterestadual(o.UF, d.UF, chkImportado.Checked, o.AliquotaInterna));
            txtInterna.Text = Num.Pct(d.AliquotaInterna);
            txtFcp.Text = Num.Pct(d.FCP);
            lblInterTitulo.Text = mesmoEstado ? "Alíquota da venda interna (%)" : "Alíquota interestadual (%)";
            chkImportado.Enabled = !mesmoEstado;
            carregando = false;
            Recalcular();
        }

        void DestinoMudou()
        {
            var novo = Destino;
            if (novo == null) return;
            // Troca a MVA das linhas que estavam vazias ou com a MVA padrão do estado anterior.
            foreach (DataGridViewRow r in grid.Rows)
            {
                decimal mva;
                bool ok = Num.TryParse(Convert.ToString(r.Cells[cMva].Value), false, out mva);
                bool trocar = ok && (mva == 0m || (destinoAnterior != null && mva == destinoAnterior.MvaPadrao));
                if (trocar) r.Cells[cMva].Value = novo.MvaPadrao > 0 ? Num.Pct(novo.MvaPadrao) : "";
            }
            destinoAnterior = novo;
            AtualizarAliquotas();
        }

        void AtualizarTituloMva()
        {
            bool original = rbMvaOriginal.Checked;
            grid.Columns[cMva].HeaderText = original ? "MVA original (%)" : "MVA final (%)";
        }

        void AdicionarLinha()
        {
            int i = grid.Rows.Add();
            var r = grid.Rows[i];
            for (int c = 0; c < grid.ColumnCount; c++) r.Cells[c].Value = "";
            var d = Destino;
            if (d != null && d.MvaPadrao > 0) r.Cells[cMva].Value = Num.Pct(d.MvaPadrao);
            IrParaValor(i);
            Recalcular();
        }

        /// <summary>Coloca o cursor na célula "Valor dos produtos" da linha, pronta para digitar.</summary>
        void IrParaValor(int linha)
        {
            if (linha < 0 || linha >= grid.Rows.Count) return;
            try { grid.CurrentCell = grid.Rows[linha].Cells[cValor]; } catch { }
            if (grid.IsHandleCreated) grid.Focus();
        }

        void RemoverLinha()
        {
            if (grid.Rows.Count == 0) return;
            int i = grid.CurrentCell != null ? grid.CurrentCell.RowIndex : grid.Rows.Count - 1;
            if (grid.IsCurrentCellInEditMode) grid.CancelEdit();
            if (grid.Rows.Count <= 1)
            {
                foreach (int c in new[] { cDesc, cValor, cFrete, cIpi }) grid.Rows[0].Cells[c].Value = "";
            }
            else grid.Rows.RemoveAt(i);
            Recalcular();
        }

        void LimparTudo()
        {
            if (grid.IsCurrentCellInEditMode) grid.CancelEdit();
            grid.Rows.Clear();
            AdicionarLinha();
        }

        void EdicaoMudou(object sender, EventArgs e)
        {
            Recalcular();
        }

        void CelulaEditada(int linha, int coluna)
        {
            if (linha < 0 || coluna < cValor || coluna > cMva) { Recalcular(); return; }
            var cel = grid.Rows[linha].Cells[coluna];
            string texto = Convert.ToString(cel.Value);
            decimal v;
            bool dinheiro = coluna != cMva;
            if (string.IsNullOrWhiteSpace(texto))
            {
                cel.Value = "";
                if (coluna == cMva) LembrarMva(0m);
            }
            else if (Num.TryParse(texto, dinheiro, out v))
            {
                cel.Value = dinheiro ? Num.Dinheiro(v) : Num.Pct(v);
                if (coluna == cMva) LembrarMva(v);
            }
            Recalcular();
        }

        /// <summary>Guarda a MVA digitada como padrão do estado de destino.</summary>
        void LembrarMva(decimal mva)
        {
            var d = Destino;
            if (d == null || d.MvaPadrao == mva) return;
            d.MvaPadrao = mva;
            TabelaEstados.Salvar(estados);
        }

        string TextoCelula(DataGridViewRow r, int c)
        {
            if (grid.IsCurrentCellInEditMode && grid.EditingControl != null && grid.CurrentCell != null
                && grid.CurrentCell.RowIndex == r.Index && grid.CurrentCell.ColumnIndex == c)
                return grid.EditingControl.Text;
            return Convert.ToString(r.Cells[c].Value);
        }

        bool LerCelula(DataGridViewRow r, int c, out decimal v)
        {
            bool ok = Num.TryParse(TextoCelula(r, c), c != cMva, out v);
            var cel = r.Cells[c];
            if (!ok)
            {
                v = 0m;
                cel.Style.BackColor = CorErro;
                cel.ToolTipText = "Valor inválido. Digite só números, por exemplo: 2670,00";
            }
            else if (cel.Style.BackColor == CorErro)
            {
                cel.Style.BackColor = Color.Empty;
                cel.ToolTipText = "";
            }
            return ok;
        }

        static decimal LerPct(TextBox t)
        {
            decimal v;
            bool ok = Num.TryParse(t.Text, false, out v) && v < 100m;
            t.BackColor = ok ? SystemColors.Window : CorErro;
            return ok ? v : 0m;
        }

        static void Definir(DataGridViewCell c, string texto)
        {
            if (!Equals(c.Value, texto)) c.Value = texto;
        }

        static void DefinirTitulo(DataGridViewColumn c, string texto)
        {
            if (c.HeaderText != texto) c.HeaderText = texto;
        }

        // Últimos valores calculados (usados no resumo)
        ResultadoItem totalCalc = new ResultadoItem();
        decimal somaValor, somaFrete, somaIpi, aliqInterCalc, aliqInternaCalc, fcpCalc;
        readonly List<KeyValuePair<Item, ResultadoItem>> itensCalc = new List<KeyValuePair<Item, ResultadoItem>>();

        void Recalcular()
        {
            if (carregando || grid == null || lblComo == null) return;
            var o = Origem;
            var d = Destino;
            if (o == null || d == null) return;

            decimal inter = LerPct(txtInter);
            decimal interna = LerPct(txtInterna);
            decimal fcp = LerPct(txtFcp);
            bool interestadual = o.UF != d.UF;
            bool ajustar = rbMvaOriginal.Checked && interestadual;
            var p = new Parametros { AliqOperacao = inter, AliqInternaDestino = interna, Fcp = fcp, AjustarMva = ajustar };

            var total = new ResultadoItem();
            decimal sValor = 0, sFrete = 0, sIpi = 0;
            itensCalc.Clear();

            foreach (DataGridViewRow r in grid.Rows)
            {
                decimal valor, frete, ipi, mva;
                LerCelula(r, cValor, out valor);
                LerCelula(r, cFrete, out frete);
                LerCelula(r, cIpi, out ipi);
                LerCelula(r, cMva, out mva);

                if (valor == 0m && frete == 0m && ipi == 0m)
                {
                    foreach (int c in new[] { cMvaUsada, cBase, cDevido, cDestacado, cPagar, cFcp, cTotal }) Definir(r.Cells[c], "");
                    continue;
                }

                var it = new Item { Descricao = Convert.ToString(r.Cells[cDesc].Value), Valor = valor, Frete = frete, Ipi = ipi, Mva = mva };
                var res = Calculo.CalcularItem(it, p);
                itensCalc.Add(new KeyValuePair<Item, ResultadoItem>(it, res));

                Definir(r.Cells[cMvaUsada], Num.Pct(res.MvaUsada));
                Definir(r.Cells[cBase], Num.Dinheiro(res.BaseST));
                Definir(r.Cells[cDevido], Num.Dinheiro(res.IcmsSTDevido));
                Definir(r.Cells[cDestacado], Num.Dinheiro(res.IcmsProprio));
                Definir(r.Cells[cPagar], Num.Dinheiro(res.IcmsSTPagar));
                Definir(r.Cells[cFcp], Num.Dinheiro(res.FcpST));
                Definir(r.Cells[cTotal], Num.Dinheiro(res.TotalNota));

                total.Somar(res);
                sValor += valor; sFrete += frete; sIpi += ipi;
            }

            totalCalc = total;
            somaValor = sValor; somaFrete = sFrete; somaIpi = sIpi;
            aliqInterCalc = inter; aliqInternaCalc = interna; fcpCalc = fcp;

            // Títulos com as alíquotas do momento
            DefinirTitulo(grid.Columns[cDevido], "ICMS-ST devido " + Num.PctS(interna) + " (R$)");
            DefinirTitulo(grid.Columns[cDestacado], "ICMS destacado " + Num.PctS(inter) + " (R$)");
            grid.Columns[cMvaUsada].Visible = ajustar;
            grid.Columns[cFcp].Visible = fcp > 0m;
            capDevido.Text = "ICMS-ST devido (" + Num.PctS(interna) + ")";
            capDestacado.Text = "(−) ICMS destacado (" + Num.PctS(inter) + ")";

            valBase.Text = Num.Reais(total.BaseST);
            valDevido.Text = Num.Reais(total.IcmsSTDevido);
            valDestacado.Text = Num.Reais(total.IcmsProprio);
            valPagar.Text = Num.Reais(total.IcmsSTPagar);
            valFcp.Text = Num.Reais(total.FcpST);
            valTotal.Text = Num.Reais(total.TotalNota);
            cardFcp.Visible = fcp > 0m;

            lblInfo.Text = TextoInfo(o, d, inter, interna, fcp, ajustar);
            lblComo.Text = TextoComo(inter, interna, fcp);
            grid.Invalidate();
        }

        string TextoInfo(Estado o, Estado d, decimal inter, decimal interna, decimal fcp, bool ajustar)
        {
            if (o.UF == d.UF)
                return "Venda dentro do mesmo estado (" + o.UF + "): ICMS próprio e ICMS-ST pela alíquota interna de " + Num.PctS(inter) +
                       ". A MVA é usada sem ajuste.";

            decimal auto = Calculo.AliquotaInterestadual(o.UF, d.UF, chkImportado.Checked, o.AliquotaInterna);
            string motivo;
            if (inter != auto) motivo = "alíquota interestadual digitada à mão: " + Num.PctS(inter);
            else if (chkImportado.Checked) motivo = "mercadoria importada = 4%";
            else if (inter == 7m) motivo = "saindo do Sul/Sudeste para N/NE/CO/ES = 7%";
            else motivo = "venda entre estados = 12%";

            string s = o.UF + " → " + d.UF + ":  " + motivo + "   •   alíquota interna " + d.UF + " = " + Num.PctS(interna);
            if (fcp > 0m) s += " + FCP " + Num.PctS(fcp);
            if (!string.IsNullOrEmpty(d.Obs)) s += "   (" + d.Obs + ")";

            if (ajustar)
                s += interna > inter
                    ? "\nMVA ajustada = [(1 + MVA original) × (1 − " + Num.PctS(inter) + ") ÷ (1 − " + Num.PctS(interna) + ")] − 1"
                    : "\nA alíquota interna não é maior que a interestadual: a MVA original é usada sem ajuste.";
            else
                s += "\nA MVA digitada é usada direto (já ajustada).";
            return s;
        }

        string TextoComo(decimal inter, decimal interna, decimal fcp)
        {
            if (itensCalc.Count == 0) return "Digite o valor dos produtos na coluna amarela \"Valor dos produtos\".";
            string s;
            if (itensCalc.Count > 1)
            {
                s = "Soma de " + itensCalc.Count + " produtos. Conta de cada um: (Valor + Frete + IPI) × (1 + MVA) × " +
                    Num.PctS(interna) + " − ICMS destacado (" + Num.PctS(inter) + ") = ICMS-ST a pagar.";
            }
            else
            {
                var it = itensCalc[0].Key;
                var r = itensCalc[0].Value;
                decimal baseSemMva = it.Valor + it.Frete + it.Ipi;
                s = "Conta:  " + Num.Dinheiro(baseSemMva) + " × (1 + " + Num.PctS(r.MvaUsada) + ") = " + Num.Dinheiro(r.BaseST) +
                    "   →   × " + Num.PctS(interna) + " = " + Num.Dinheiro(r.IcmsSTDevido) +
                    "   →   − " + Num.Dinheiro(r.IcmsProprio) + " (" + Num.PctS(inter) + " de " + Num.Dinheiro(r.BaseProprio) +
                    ") = " + Num.Dinheiro(r.IcmsSTPagar) + " de ICMS-ST";
            }
            if (fcp > 0m)
                s += "\nFCP-ST: " + Num.Dinheiro(totalCalc.BaseST) + " × " + Num.PctS(fcp) + " = " + Num.Dinheiro(totalCalc.FcpST) +
                     "   •   Total da guia (ICMS-ST + FCP-ST): " + Num.Reais(totalCalc.IcmsSTPagar + totalCalc.FcpST);
            return s;
        }

        void CopiarResumo()
        {
            if (grid.IsCurrentCellInEditMode) grid.EndEdit();
            Recalcular();
            var o = Origem;
            var d = Destino;
            if (itensCalc.Count == 0)
            {
                MessageBox.Show(this, "Digite o valor dos produtos primeiro.", "Calculadora ICMS-ST", MessageBoxButtons.OK, MessageBoxIcon.Information);
                return;
            }
            var t = totalCalc;
            var sb = new StringBuilder();
            sb.AppendLine("CÁLCULO DO ICMS-ST");
            sb.AppendLine("Origem → destino: " + o.UF + " → " + d.UF);
            sb.AppendLine("Alíquota " + (o.UF == d.UF ? "interna" : "interestadual") + ": " + Num.PctS(aliqInterCalc) +
                          "  |  Alíquota interna " + d.UF + ": " + Num.PctS(aliqInternaCalc) +
                          (fcpCalc > 0 ? " + FCP " + Num.PctS(fcpCalc) : ""));
            sb.AppendLine();
            int n = 1;
            foreach (var kv in itensCalc)
            {
                var it = kv.Key;
                var r = kv.Value;
                string nome = string.IsNullOrWhiteSpace(it.Descricao) ? "Produto " + n : it.Descricao.Trim();
                string mva = "MVA " + Num.PctS(r.MvaUsada) + (r.MvaUsada != it.Mva ? " (original " + Num.PctS(it.Mva) + ")" : "");
                sb.AppendLine(n + ") " + nome + ": " + Num.Reais(it.Valor) +
                              (it.Frete > 0 ? " + frete " + Num.Reais(it.Frete) : "") +
                              (it.Ipi > 0 ? " + IPI " + Num.Reais(it.Ipi) : "") +
                              "  |  " + mva + "  |  ICMS-ST " + Num.Reais(r.IcmsSTPagar));
                n++;
            }
            sb.AppendLine();
            sb.AppendLine("Valor dos produtos: " + Num.Reais(somaValor));
            if (somaFrete > 0) sb.AppendLine("Frete: " + Num.Reais(somaFrete));
            if (somaIpi > 0) sb.AppendLine("IPI: " + Num.Reais(somaIpi));
            sb.AppendLine("Base de cálculo ICMS-ST: " + Num.Reais(t.BaseST));
            sb.AppendLine("ICMS-ST devido (" + Num.PctS(aliqInternaCalc) + "): " + Num.Reais(t.IcmsSTDevido));
            sb.AppendLine("ICMS destacado (" + Num.PctS(aliqInterCalc) + "): " + Num.Reais(t.IcmsProprio));
            sb.AppendLine("ICMS-ST a pagar: " + Num.Reais(t.IcmsSTPagar));
            if (t.FcpST > 0)
            {
                sb.AppendLine("FCP-ST: " + Num.Reais(t.FcpST));
                sb.AppendLine("Total da guia (ST + FCP): " + Num.Reais(t.IcmsSTPagar + t.FcpST));
            }
            sb.AppendLine("VALOR TOTAL DA NOTA: " + Num.Reais(t.TotalNota));

            try
            {
                Clipboard.SetText(sb.ToString());
                MessageBox.Show(this, "Resumo copiado! Agora é só colar (Ctrl+V) no WhatsApp, e-mail ou onde precisar.\n\n" + sb,
                    "Calculadora ICMS-ST", MessageBoxButtons.OK, MessageBoxIcon.Information);
            }
            catch (Exception ex)
            {
                MessageBox.Show(this, "Não foi possível copiar: " + ex.Message, "Calculadora ICMS-ST", MessageBoxButtons.OK, MessageBoxIcon.Warning);
            }
        }

        void AbrirTabela()
        {
            if (grid.IsCurrentCellInEditMode) grid.EndEdit();
            using (var f = new FormEstados(estados))
            {
                if (f.ShowDialog(this) != DialogResult.OK) return;
                string uo = Origem != null ? Origem.UF : config.Origem;
                string ud = Destino != null ? Destino.UF : config.Destino;
                estados = f.Resultado;
                TabelaEstados.Salvar(estados);
                carregando = true;
                PreencherCombos(uo, ud);
                destinoAnterior = Destino;
                carregando = false;
                AtualizarAliquotas();
            }
        }

        void MostrarAjuda()
        {
            MessageBox.Show(this,
                "COMO O ICMS-ST É CALCULADO (para cada produto)\n\n" +
                "1) ICMS destacado = (Valor dos produtos + Frete) × Alíquota interestadual\n" +
                "     • 7%  – saindo do Sul/Sudeste (menos ES) para Norte, Nordeste, Centro-Oeste ou ES\n" +
                "     • 12% – as outras vendas entre estados\n" +
                "     • 4%  – mercadoria importada\n" +
                "     • venda dentro do mesmo estado: alíquota interna do estado\n\n" +
                "2) MVA ajustada (só se você marcar \"MVA original\"):\n" +
                "     [(1 + MVA original) × (1 − alíq. interestadual) ÷ (1 − alíq. interna do destino)] − 1\n\n" +
                "3) Base C. + MVA = (Valor + Frete + IPI) × (1 + MVA)\n" +
                "4) ICMS-ST devido = Base C. + MVA × Alíquota interna do destino\n" +
                "5) ICMS-ST a pagar = ICMS-ST devido − ICMS destacado\n" +
                "6) FCP-ST (só nos estados que cobram, ex.: RJ) = Base C. + MVA × % do FCP\n" +
                "7) Valor total da nota = Valor + Frete + IPI + ICMS-ST + FCP-ST\n\n" +
                "É a mesma conta da planilha:\n(BASE C + (BASE C × MVA)) × ALÍQUOTA INTERNA − ICMS DESTACADO = ICMS ST\n\n" +
                "Cada estado tem a sua alíquota interna (botão \"Tabela de estados\"). " +
                "A MVA depende do produto (NCM) e do estado: confirme com o contador. " +
                "A MVA que você digita fica guardada para aquele estado de destino.",
                "Como é calculado", MessageBoxButtons.OK, MessageBoxIcon.Information);
        }

        void SalvarConfig()
        {
            if (Origem != null) config.Origem = Origem.UF;
            if (Destino != null) config.Destino = Destino.UF;
            config.MvaOriginal = rbMvaOriginal.Checked;
            config.Salvar();
        }
    }
}
