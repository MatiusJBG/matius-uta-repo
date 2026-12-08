package com.example.androidg06;

import java.util.List;

import retrofit2.Call;
import retrofit2.http.DELETE;
import retrofit2.http.Field;
import retrofit2.http.FormUrlEncoded;
import retrofit2.http.GET;
import retrofit2.http.POST;
import retrofit2.http.PUT;
import retrofit2.http.Query;

public interface ApiService {
    @GET("SOA/api.php")
    Call<List<Estudiante>> getEstudiantes();

    @POST("SOA/api.php")
    @FormUrlEncoded
    Call<Void> insertarEstudiantes(
            @Field("txtCedula") String cedula,
            @Field("txtNombre") String nombre,
            @Field("txtApellido") String apellido,
            @Field("txtTelefono") String telefono,
            @Field("txtDireccion") String direccion
    );

    @PUT("SOA/api.php")
    Call<Void> actualizarEstudiante(
            @Query("txtCedula") String cedula,
            @Query("txtNombre") String nombre,
            @Query("txtApellido") String apellido,
            @Query("txtTelefono") String telefono,
            @Query("txtDireccion") String direccion
    );

    @DELETE("SOA/api.php")
    Call<Void> eliminarEstudiante(
            @Query("txtCedula") String cedula
    );
}
