import React from 'react';

interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  isLoading?: boolean;
  variant?: 'primary' | 'secondary' | 'danger';
  size?: 'sm' | 'md' | 'lg';
}

export const Button: React.FC<ButtonProps> = ({
  children,
  isLoading = false,
  variant = 'primary',
  size = 'md',
  className = '',
  ...props
}) => {
  const baseClasses =
    'inline-flex items-center justify-center font-semibold rounded-lg shadow-sm focus:outline-none focus-visible:ring-2 focus-visible:ring-primary-500 focus-visible:ring-offset-2 dark:focus-visible:ring-offset-slate-900 transition-colors duration-200 disabled:cursor-not-allowed disabled:opacity-50 active:scale-[0.98] motion-reduce:transform-none';

  const variantClasses = {
    primary: 'text-white bg-primary-600 hover:bg-primary-700 focus-visible:ring-primary-500',
    secondary:
      'text-slate-700 dark:text-slate-200 bg-[var(--surface)] border border-[var(--border)] hover:bg-[var(--muted)] focus-visible:ring-primary-500',
    danger: 'text-white bg-red-600 hover:bg-red-700 focus-visible:ring-red-500',
  };

  const sizeClasses = {
    sm: 'px-3 py-1.5 text-xs min-h-[36px] touch-manipulation',
    md: 'px-4 py-2 text-sm min-h-[44px] touch-manipulation',
    lg: 'px-6 py-3 text-base min-h-[48px] touch-manipulation',
  };

  return (
    <button
      className={`${baseClasses} ${variantClasses[variant]} ${sizeClasses[size]} ${className}`}
      disabled={isLoading || props.disabled}
      aria-busy={isLoading}
      aria-disabled={isLoading || props.disabled}
      {...props}
    >
      {isLoading ? (
        <>
          <svg className="animate-spin -ml-1 mr-3 h-5 w-5" xmlns="http://www.w3.org/2000/svg" fill="none" viewBox="0 0 24 24">
            <circle className="opacity-25" cx="12" cy="12" r="10" stroke="currentColor" strokeWidth="4"></circle>
            <path className="opacity-75" fill="currentColor" d="M4 12a8 8 0 018-8V0C5.373 0 0 5.373 0 12h4zm2 5.291A7.962 7.962 0 014 12H0c0 3.042 1.135 5.824 3 7.938l3-2.647z"></path>
          </svg>
          {variant === 'primary' ? 'Processando...' : ''}
        </>
      ) : (
        children
      )}
    </button>
  );
};