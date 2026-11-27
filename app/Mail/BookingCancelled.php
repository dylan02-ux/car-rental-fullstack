<?php

namespace App\Mail;

use App\Models\Booking;
use Illuminate\Bus\Queueable;
use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;
use Illuminate\Queue\SerializesModels;

class BookingCancelled extends Mailable
{
    use Queueable, SerializesModels;

    public function __construct(public Booking $booking, public ?string $note = null)
    {
        $this->booking->loadMissing('car', 'user');
    }

    public function envelope(): Envelope
    {
        return new Envelope(
            subject: "Booking cancelled: {$this->booking->reference}",
        );
    }

    public function content(): Content
    {
        return new Content(markdown: 'mail.bookings.cancelled');
    }
}
