using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;

namespace WinFormsAppTest
{
    public partial class Form2 : Form
    {
        public Form2()
        {
            InitializeComponent();
        }

        private void label1_Click(object sender, EventArgs e)
        {

        }

        private void label1_Click_1(object sender, EventArgs e)
        {

        }

        private void buttonAdd_Click(object sender, EventArgs e)
        {
            int firstNumber = Int32.Parse(textFirstNumber.Text);
            int secondNumber = Convert.ToInt32(textSecondNumber.Text);

            int result = firstNumber + secondNumber;

            textResultNumber.Text = result.ToString();
        }

        private void textFirstNumber_TextChanged(object sender, EventArgs e)
        {

        }

        private void buttonFactorial_Click(object sender, EventArgs e)
        {
            int number = Int32.Parse(textFirstNumber.Text);
            
            Mathematics mathematics = new Mathematics();

            textResultNumber.Text = mathematics.Factorial(number).ToString();
        }
    }
}
