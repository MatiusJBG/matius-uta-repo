using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.ValueObjects;
using SOLIDPrinciples.Application.Interfaces;
using SOLIDPrinciples.Infrastructure.Notifications;
using SOLIDPrinciples.Infrastructure.Persistence;
using System.Collections.ObjectModel;

namespace SOLIDPrinciples.Application.Services;

public class AppointmentService
{
    private List<Appointment> _appointments = new List<Appointment>(); //ESTO DEBERÍA ESTAR EN EL REPOSITORIO,
                                                                       //PERO SE DEJA AQUÍ PARA SIMULAR LA VALIDACIÓN
                                                                       //DE REGLA DE NEGOCIO ANTES DE GUARDAR EN EL REPOSITORIO

    private readonly IAppointmentRespository _repository;
    private readonly IEmailService _emailService;
    private readonly ISmsService _smsService;

    public AppointmentService(
        IAppointmentRespository repository,
        IEmailService emailService,
        ISmsService smsService
        )
    {
        _repository = repository;
        _emailService = emailService;
        _smsService = smsService;

    }

    #region CONSTRUCTORES ANTIGUOS

    //public AppointmentService(
    //AppointmentRepository repository,
    //IEmailService emailService,
    //ISmsService smsService
    //)
    //{
    //    _repository = repository;
    //    _emailService = emailService;
    //    _smsService = smsService;

    //}

    //MODIFICADO
    //public AppointmentService(
    //    AppointmentRepository repository,
    //    EmailNotificationService notification
    //)
    //{
    //    _repository = repository;
    //    _notification = notification;
    //}

    //CODIGO NUEVO
    //public AppointmentService(
    //AppointmentRepository repository,
    //IEmailService emailService
    //)
    //{
    //    _repository = repository;
    //    _emailService = emailService;
    //}
    #endregion



    #region MÉTODOS ANTIGUO

    //public void Schedule(Appointment appointment, Email patientEmail)
    //{
    //    Console.WriteLine("Programar cita...");

    //    // VALIDACIÓN REGLA DE NEGOCIO: Verificar que el dentista no tenga otra cita en el mismo horario
    //    if (
    //        _appointments.Any(a =>
    //            a.DentistId == appointment.DentistId
    //            && a.TimeInterval.Start == appointment.TimeInterval.Start
    //        )
    //    )
    //    {
    //        Console.WriteLine("El dentista está ocupadO en ese momento.");
    //        return;
    //    }

    //    // AGREGAR LA CITA AL LISTADO DE CITAS
    //    _appointments.Add(appointment);

    //    // GUARDAR EN ARCHIVO
    //    _repository.Save(appointment);

    //    // ENVIAR CORREO ELECTRÓNICO AL PACIENTE
    //    //_notification.Send(patientEmail); // ANTIGUA
    //    _emailService.Send(patientEmail);   //NUEVO

    //    // VISUALIZAR MENSAJE DE CONFIRMACIÓN
    //    Console.WriteLine("Cita programada con éxito.");
    //}
    #endregion

    public void Schedule(Appointment appointment, Email patientEmail, Patient patient)
    {
        Console.WriteLine("Programar cita...");

        // VALIDACIÓN REGLA DE NEGOCIO: Verificar que el dentista no tenga otra cita en el mismo horario
        if (
            _appointments.Any(a =>
                a.DentistId == appointment.DentistId
                && a.TimeInterval.Start == appointment.TimeInterval.Start
            )
        )
        {
            Console.WriteLine("El dentista está ocupadO en ese momento.");
            return;
        }

        // AGREGAR LA CITA AL LISTADO DE CITAS
        _appointments.Add(appointment);

        // GUARDAR EN ARCHIVO
        _repository.Save(appointment);

        // ENVIAR CORREO ELECTRÓNICO AL PACIENTE
        //_notification.Send(patientEmail); // ANTIGUA
        _emailService.Send(patientEmail);   //NUEVO
        _smsService.Send(patient);

        // VISUALIZAR MENSAJE DE CONFIRMACIÓN
        Console.WriteLine("Cita programada con éxito.");
    }

}
