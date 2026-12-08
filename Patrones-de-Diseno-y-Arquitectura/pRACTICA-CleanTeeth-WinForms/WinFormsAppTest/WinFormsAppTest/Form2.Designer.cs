namespace WinFormsAppTest
{
    partial class Form2
    {
        /// <summary>
        /// Required designer variable.
        /// </summary>
        private System.ComponentModel.IContainer components = null;

        /// <summary>
        /// Clean up any resources being used.
        /// </summary>
        /// <param name="disposing">true if managed resources should be disposed; otherwise, false.</param>
        protected override void Dispose(bool disposing)
        {
            if (disposing && (components != null))
            {
                components.Dispose();
            }
            base.Dispose(disposing);
        }

        #region Windows Form Designer generated code

        /// <summary>
        /// Required method for Designer support - do not modify
        /// the contents of this method with the code editor.
        /// </summary>
        private void InitializeComponent()
        {
            textBoxFirstNumber = new Label();
            textFirstNumber = new TextBox();
            textSecondNumber = new TextBox();
            label1 = new Label();
            textResultNumber = new TextBox();
            label2 = new Label();
            buttonAdd = new Button();
            buttonFactorial = new Button();
            SuspendLayout();
            // 
            // textBoxFirstNumber
            // 
            textBoxFirstNumber.AutoSize = true;
            textBoxFirstNumber.Location = new Point(217, 72);
            textBoxFirstNumber.Name = "textBoxFirstNumber";
            textBoxFirstNumber.Size = new Size(132, 20);
            textBoxFirstNumber.TabIndex = 0;
            textBoxFirstNumber.Text = "Ingrese un numero";
            textBoxFirstNumber.Click += label1_Click;
            // 
            // textFirstNumber
            // 
            textFirstNumber.Location = new Point(368, 72);
            textFirstNumber.Name = "textFirstNumber";
            textFirstNumber.Size = new Size(125, 27);
            textFirstNumber.TabIndex = 1;
            textFirstNumber.TextChanged += textFirstNumber_TextChanged;
            // 
            // textSecondNumber
            // 
            textSecondNumber.Location = new Point(368, 133);
            textSecondNumber.Name = "textSecondNumber";
            textSecondNumber.Size = new Size(125, 27);
            textSecondNumber.TabIndex = 3;
            // 
            // label1
            // 
            label1.AutoSize = true;
            label1.Location = new Point(217, 133);
            label1.Name = "label1";
            label1.Size = new Size(144, 20);
            label1.TabIndex = 2;
            label1.Text = "Ingrese otro numero";
            label1.Click += label1_Click_1;
            // 
            // textResultNumber
            // 
            textResultNumber.Location = new Point(368, 216);
            textResultNumber.Name = "textResultNumber";
            textResultNumber.Size = new Size(125, 27);
            textResultNumber.TabIndex = 5;
            // 
            // label2
            // 
            label2.AutoSize = true;
            label2.Location = new Point(217, 216);
            label2.Name = "label2";
            label2.Size = new Size(75, 20);
            label2.TabIndex = 4;
            label2.Text = "Resultado";
            // 
            // buttonAdd
            // 
            buttonAdd.Location = new Point(368, 299);
            buttonAdd.Name = "buttonAdd";
            buttonAdd.Size = new Size(94, 29);
            buttonAdd.TabIndex = 6;
            buttonAdd.Text = "Sumar";
            buttonAdd.UseVisualStyleBackColor = true;
            buttonAdd.Click += buttonAdd_Click;
            // 
            // buttonFactorial
            // 
            buttonFactorial.Location = new Point(508, 299);
            buttonFactorial.Name = "buttonFactorial";
            buttonFactorial.Size = new Size(94, 29);
            buttonFactorial.TabIndex = 7;
            buttonFactorial.Text = "Sumar";
            buttonFactorial.UseVisualStyleBackColor = true;
            buttonFactorial.Click += buttonFactorial_Click;
            // 
            // Form2
            // 
            AutoScaleDimensions = new SizeF(8F, 20F);
            AutoScaleMode = AutoScaleMode.Font;
            ClientSize = new Size(800, 450);
            Controls.Add(buttonFactorial);
            Controls.Add(buttonAdd);
            Controls.Add(textResultNumber);
            Controls.Add(label2);
            Controls.Add(textSecondNumber);
            Controls.Add(label1);
            Controls.Add(textFirstNumber);
            Controls.Add(textBoxFirstNumber);
            Name = "Form2";
            Text = "Form2";
            ResumeLayout(false);
            PerformLayout();
        }

        #endregion

        private Label textBoxFirstNumber;
        private TextBox textFirstNumber;
        private TextBox textSecondNumber;
        private Label label1;
        private TextBox textResultNumber;
        private Label label2;
        private Button buttonAdd;
        private Button buttonFactorial;
    }
}