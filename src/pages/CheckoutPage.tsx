import { FormEvent, useState } from 'react';
import { Link } from 'react-router-dom';
import { useCart } from '../context/CartContext';
import { formatPrice } from '../lib/format';
import { hasSupabaseConfig, supabase } from '../lib/supabase';

export function CheckoutPage() {
  const { items, subtotal, clearCart } = useCart();
  const [status, setStatus] = useState('');

  async function placeOrder(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    if (items.length === 0) return;
    if (!hasSupabaseConfig) {
      setStatus('Connect Supabase to save real orders.');
      return;
    }

    const form = new FormData(event.currentTarget);
    const { data: order, error } = await supabase
      .from('orders')
      .insert({
        customer_name: String(form.get('customer_name')),
        phone: String(form.get('phone')),
        email: String(form.get('email')) || null,
        address: String(form.get('address')),
        notes: String(form.get('notes')) || null,
        total: subtotal,
        status: 'pending',
      })
      .select()
      .single();

    if (error || !order) {
      setStatus(error?.message || 'Could not place order.');
      return;
    }

    const { error: itemError } = await supabase.from('order_items').insert(
      items.map((item) => ({
        order_id: order.id,
        product_id: item.product.id,
        product_name: item.product.name,
        quantity: item.quantity,
        price: item.product.price,
      })),
    );

    if (itemError) {
      setStatus(itemError.message);
      return;
    }

    clearCart();
    event.currentTarget.reset();
    setStatus('Order placed successfully. We will contact you soon.');
  }

  return (
    <section className="mx-auto grid max-w-6xl gap-8 px-4 py-12 sm:px-6 lg:grid-cols-[1fr_380px] lg:px-8">
      <form className="rounded-md border border-slate-200 bg-white p-6" onSubmit={placeOrder}>
        <h1 className="text-3xl font-black">Checkout</h1>
        <div className="mt-6 grid gap-4 sm:grid-cols-2">
          <input className="field" name="customer_name" placeholder="Customer Name" required />
          <input className="field" name="phone" placeholder="Phone Number" required />
          <input className="field sm:col-span-2" name="email" type="email" placeholder="Email (optional)" />
          <textarea className="field min-h-28 sm:col-span-2" name="address" placeholder="Delivery Address" required />
          <textarea className="field min-h-24 sm:col-span-2" name="notes" placeholder="Order Notes" />
        </div>
        <button className="btn-primary mt-6 w-full justify-center py-3" type="submit">Place Order</button>
        {status && <p className="mt-4 rounded-md bg-slate-50 p-3 text-sm text-slate-700">{status}</p>}
      </form>
      <aside className="h-fit rounded-md border border-slate-200 bg-white p-6">
        <h2 className="text-xl font-black">Order summary</h2>
        <div className="mt-5 space-y-4">
          {items.length === 0 && (
            <p className="text-sm text-slate-600">
              Your cart is empty. <Link className="font-bold text-trust" to="/products">Shop products</Link>
            </p>
          )}
          {items.map((item) => (
            <div key={item.product.id} className="flex justify-between gap-3 text-sm">
              <span>{item.product.name} x {item.quantity}</span>
              <span className="font-bold">{formatPrice(item.product.price * item.quantity)}</span>
            </div>
          ))}
        </div>
        <div className="mt-5 border-t border-slate-200 pt-5">
          <div className="flex justify-between text-lg font-black">
            <span>Total</span>
            <span>{formatPrice(subtotal)}</span>
          </div>
        </div>
      </aside>
    </section>
  );
}
