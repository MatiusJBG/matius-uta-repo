using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Practica001.Migrations
{
    /// <inheritdoc />
    public partial class UpdateProductoFields : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Version",
                table: "PRODUCTOS");

            migrationBuilder.AddColumn<string>(
                name: "DESCRIPCION",
                table: "PRODUCTOS",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "");
                
            migrationBuilder.AddColumn<string>(
                name: "IMAGEN_URL",
                table: "PRODUCTOS",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "");
                
            migrationBuilder.AddColumn<bool>(
                name: "ACTIVO",
                table: "PRODUCTOS",
                type: "bit",
                nullable: false,
                defaultValue: true);

            migrationBuilder.AddColumn<byte[]>(
                name: "ROW_VERSION",
                table: "PRODUCTOS",
                type: "rowversion",
                rowVersion: true,
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "DESCRIPCION",
                table: "PRODUCTOS");

            migrationBuilder.DropColumn(
                name: "IMAGEN_URL",
                table: "PRODUCTOS");

            migrationBuilder.DropColumn(
                name: "ACTIVO",
                table: "PRODUCTOS");

            migrationBuilder.DropColumn(
                name: "ROW_VERSION",
                table: "PRODUCTOS");

            migrationBuilder.AddColumn<int>(
                name: "Version",
                table: "PRODUCTOS",
                type: "int",
                nullable: false,
                defaultValue: 0);
        }
    }
}
