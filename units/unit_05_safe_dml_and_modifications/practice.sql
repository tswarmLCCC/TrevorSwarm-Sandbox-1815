-- Active: 1792420200819@@127.0.0.1@5432@cmap1815
select * 
into temp salesemps
  from employees
  where department = 'Sales';

select * from salesemps